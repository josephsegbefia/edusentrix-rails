# frozen_string_literal: true

module Scheduling
  # Authoritative live preview for the visual daily schedule editor (ED2-07S-R1).
  class EditorPreview
    Result = Data.define(
      :intervals, :findings, :guidance, :allocation, :teaching_blocks,
      :free_time, :preview_state, :window, :weekdays, :document
    )

    def initialize(school:, document:)
      @school = school
      @document = EditorDocument.from_hash(document)
    end

    def call
      findings = EditorDocument.validate(@document)
      window_errors = findings.select { |f| f.code.to_s.in?(%w[invalid_window_order zero_duration_window invalid_time_format missing_times]) }

      if window_errors.any?
        return Result.new(
          intervals: [],
          findings: findings,
          guidance: [],
          allocation: {},
          teaching_blocks: [],
          free_time: FreeTimeAdvisor::Result.new(free_intervals: [], suggestions: [], findings: []),
          preview_state: "invalid",
          window: nil,
          weekdays: Array(@document["weekdays"]).map(&:to_i),
          document: @document
        )
      end

      error_blockers = findings.select(&:error?)
      composed = begin
        DayComposer.new(EditorDocument.composer_input(@document)).call
      rescue ArgumentError => e
        return Result.new(
          intervals: [],
          findings: findings + [ Finding.new(code: "compose_error", severity: "error", message: e.message) ],
          guidance: [],
          allocation: {},
          teaching_blocks: [],
          free_time: FreeTimeAdvisor::Result.new(free_intervals: [], suggestions: [], findings: []),
          preview_state: "invalid",
          window: nil,
          weekdays: Array(@document["weekdays"]).map(&:to_i),
          document: @document
        )
      end

      # Core Daily Schedules no longer applies structural combined periods.
      # Extended subject lessons belong to Timetable (ED2-07C / ED2-07D).
      if Array(@document["combined_units"]).flatten.any?
        findings += [
          Finding.new(
            code: "combined_units_ignored",
            severity: "info",
            message: "Combined teaching periods are arranged in Timetable, not Daily Schedules."
          )
        ]
      end
      intervals = composed.intervals
      teaching = composed.teaching_blocks

      opens = @document["opens_at"].presence || @document["teaching_starts_at"]
      closes = @document["closes_at"].presence || @document["teaching_ends_at"]
      free = if opens.present? && closes.present? && AnswerValidator.new(school: @school).valid_window?(opens, closes)
        FreeTimeAdvisor.new(
          intervals: intervals,
          opens_at: opens,
          closes_at: closes,
          ordinary_lesson_minutes: @document["ordinary_lesson_minutes"].to_i.nonzero? || 40,
          transition_minutes: @document["transition_minutes"].to_i
        ).call
      else
        FreeTimeAdvisor::Result.new(free_intervals: [], suggestions: [], findings: [])
      end

      allocation = allocation_for(intervals, free, opens, closes)
      guidance = free.suggestions.first(3)
      state = if error_blockers.any?
        "invalid"
      elsif intervals.any?
        "live"
      else
        "empty"
      end

      Result.new(
        intervals: intervals,
        findings: findings + composed.findings + free.findings,
        guidance: guidance,
        allocation: allocation,
        teaching_blocks: teaching,
        free_time: free,
        preview_state: state,
        window: opens && closes ? { starts_at: opens, ends_at: closes } : nil,
        weekdays: Array(@document["weekdays"]).map(&:to_i),
        document: @document
      )
    end

    private

    def allocation_for(intervals, free, opens, closes)
      teaching = intervals.select { |i| i[:classification].to_s.in?(%w[ordinary_teaching]) }.sum { |i| i[:duration_minutes].to_i }
      flexible = intervals.select { |i| i[:classification].to_s == "flexible_teaching" }.sum { |i| i[:duration_minutes].to_i }
      activities = intervals.select { |i| i[:classification].to_s.in?(%w[assembly registration worship sports reading custom arrival dismissal protected_non_teaching]) }.sum { |i| i[:duration_minutes].to_i }
      breaks = intervals.select { |i| i[:classification].to_s == "break" }.sum { |i| i[:duration_minutes].to_i }
      meals = intervals.select { |i| i[:classification].to_s == "meal" }.sum { |i| i[:duration_minutes].to_i }
      transitions = intervals.select { |i| i[:classification].to_s == "transition" }.sum { |i| i[:duration_minutes].to_i }
      gaps = Array(free.free_intervals).sum { |g| g[:duration_minutes].to_i }

      breakdown = {
        "teaching" => teaching,
        "flexible_availability" => flexible,
        "activities" => activities,
        "breaks" => breaks,
        "meals" => meals,
        "transitions" => transitions,
        "free" => 0,
        "unconfigured" => gaps
      }

      if opens.present? && closes.present? && AnswerValidator.new(school: @school).valid_window?(opens, closes)
        window_total = TimeMath.duration_minutes(opens, closes)
        breakdown["window_minutes"] = window_total
        accounted = breakdown.values_at("teaching", "flexible_availability", "activities", "breaks", "meals", "transitions", "free", "unconfigured").sum
        remainder = window_total - accounted
        breakdown["unconfigured"] = breakdown["unconfigured"].to_i + remainder if remainder.positive?
      end
      breakdown
    end
  end
end
