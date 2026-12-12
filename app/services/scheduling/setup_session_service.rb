# frozen_string_literal: true

module Scheduling
  # Draft persistence for the adaptive one-question School week flow (ED2-07S-03 UI).
  class SetupSessionService
    class StaleSubmission < StandardError; end

    QUESTIONS = %w[
      q.approach
      q.operating_days
      q.group_weekdays
      q.routine_name
      q.reuse_or_new
      q.opens_closes
      q.teaching_bounds
      q.ordinary_duration
      q.period_count_or_end
      q.transition
      q.fixed_activities
      q.relative_activities
      q.flexible_windows
      q.double_periods
      q.free_time
      q.review
      q.confirm
    ].freeze

    def initialize(school:, actor:)
      @school = school
      @actor = actor
    end

    def resume_or_start!
      existing = SchedulingSetupSession.open_for(@school, @actor).order(updated_at: :desc).first
      return existing if existing

      SchedulingSetupSession.create!(
        organisation_id: @school.organisation_id,
        school: @school,
        actor: @actor,
        status: "in_progress",
        current_question: "q.approach",
        answers: {},
        metadata: { "contract" => "ed2-07s.1" }
      )
    end

    def answer!(session, question:, value:, provenance: "confirmed", expected_updated_at: nil)
      raise ArgumentError, "unknown question" unless QUESTIONS.include?(question.to_s)
      raise StaleSubmission, "session is not editable" unless session.status == "in_progress"

      SchedulingSetupSession.transaction do
        locked = SchedulingSetupSession.lock.find(session.id)
        if expected_updated_at && locked.updated_at.to_i != Time.zone.parse(expected_updated_at.to_s).to_i
          raise StaleSubmission, "stale draft submission"
        end

        locked.write_answer!(question, value, provenance: provenance)
        locked.update!(current_question: next_question_after(question, locked))
        locked
      end
    end

    def preview_composition(session)
      answers = session.answers.transform_values { |v| v.is_a?(Hash) ? v["value"] : v }
      DayComposer.new(
        approach: answers["q.approach"] || "structured",
        opens_at: answers.dig("q.opens_closes", "opens_at"),
        closes_at: answers.dig("q.opens_closes", "closes_at"),
        teaching_starts_at: answers.dig("q.teaching_bounds", "starts_at") || "08:00",
        teaching_ends_at: answers.dig("q.teaching_bounds", "ends_at"),
        ordinary_lesson_minutes: answers["q.ordinary_duration"] || 40,
        transition_minutes: answers["q.transition"] || 0,
        desired_period_count: answers.dig("q.period_count_or_end", "period_count"),
        fixed_activities: Array(answers["q.fixed_activities"]),
        relative_activities: Array(answers["q.relative_activities"]),
        flexible_windows: Array(answers["q.flexible_windows"])
      ).call
    end

    def materialize_draft_routine!(session)
      result = preview_composition(session)
      raise ArgumentError, "composition has errors" if result.findings.any?(&:error?)

      answers = session.answers.transform_values { |v| v.is_a?(Hash) ? v["value"] : v }
      SchedulingRoutine.transaction do
        routine = SchedulingRoutine.create!(
          organisation_id: @school.organisation_id,
          school: @school,
          name: answers["q.routine_name"].presence || "Draft routine",
          status: "draft",
          approach: answers["q.approach"] || "structured",
          timezone: @school.timezone,
          opens_at_local: answers.dig("q.opens_closes", "opens_at"),
          closes_at_local: answers.dig("q.opens_closes", "closes_at"),
          teaching_starts_at_local: answers.dig("q.teaching_bounds", "starts_at"),
          teaching_ends_at_local: answers.dig("q.teaching_bounds", "ends_at"),
          ordinary_lesson_minutes: answers["q.ordinary_duration"] || 40,
          transition_minutes: answers["q.transition"] || 0,
          metadata: { "setup_session_id" => session.id }
        )
        result.intervals.each do |row|
          routine.intervals.create!(
            classification: row[:classification],
            label: row[:label],
            starts_at_local: row[:starts_at_local],
            ends_at_local: row[:ends_at_local],
            duration_minutes: row[:duration_minutes],
            placement_rule: row[:placement_rule] || "fixed",
            placement_payload: row[:placement_payload] || {},
            period_unit: row[:period_unit],
            merged_block: row[:merged_block] || {},
            position: row[:position] || 0,
            provenance: row[:provenance] || "derived"
          )
        end
        weekdays = Array(answers["q.group_weekdays"] || answers["q.operating_days"]).map(&:to_i)
        if weekdays.any?
          routine.assignments.create!(
            organisation_id: @school.organisation_id,
            school: @school,
            weekdays: weekdays,
            status: "active",
            priority: 100
          )
        end
        session.update!(active_routine: routine, current_question: "q.review")
        routine
      end
    end

    def contract_payload(session)
      {
        "session_id" => session.id,
        "status" => session.status,
        "current_question" => session.current_question,
        "answers" => session.answers,
        "selected_operating_days" => session.answer("q.operating_days"),
        "grouped_weekdays" => session.answer("q.group_weekdays"),
        "active_routine_id" => session.active_routine_id,
        "questions" => QUESTIONS,
        "updated_at" => session.updated_at.iso8601
      }
    end

    private

    def next_question_after(question, session)
      approach = session.answer("q.approach")
      idx = QUESTIONS.index(question.to_s) || 0
      candidate = QUESTIONS[idx + 1] || "q.review"
      if approach == "flexible" && candidate.in?(%w[q.ordinary_duration q.period_count_or_end q.double_periods])
        return "q.flexible_windows"
      end
      if approach != "flexible" && candidate == "q.flexible_windows"
        return "q.double_periods"
      end
      candidate
    end
  end
end
