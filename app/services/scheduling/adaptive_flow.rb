# frozen_string_literal: true

module Scheduling
  # Orchestrates adaptive School week setup on top of SetupSessionService.
  class AdaptiveFlow
    WEEKDAY_LABELS = %w[Sunday Monday Tuesday Wednesday Thursday Friday Saturday].freeze

    def initialize(school:, actor:)
      @school = school
      @actor = actor
      @sessions = SetupSessionService.new(school: school, actor: actor)
    end

    def resume_or_start!
      session = @sessions.resume_or_start!
      ensure_metadata!(session)
      session
    end

    def current_question(session)
      QuestionCatalogue.fetch(session.current_question)
    rescue KeyError
      QuestionCatalogue.fetch("q.approach")
    end

    def answer_value(session, key)
      raw = session.answer(key)
      raw.is_a?(Hash) ? raw["value"] : raw
    end

    def approach_for(session)
      value = answer_value(session, "q.approach").to_s
      if value == "unsure"
        chosen = answer_value(session, "q.approach_recommend").presence || answer_value(session, "q.approach_resolved")
        chosen = chosen.to_s
        return "mixed_segment" if chosen == "mixed"
        return chosen if chosen.in?(%w[structured flexible])
        return "pending"
      end
      return "structured" if value == "structured"
      return "flexible" if value == "flexible"
      return "mixed_segment" if value == "mixed"

      "pending"
    end

    def structured?(session)
      approach_for(session).in?(%w[structured mixed_segment])
    end

    def flexible?(session)
      approach_for(session).in?(%w[flexible mixed_segment])
    end

    def recommend_approach(session)
      same_times = answer_value(session, "q.help_same_times").to_s
      same_duration = answer_value(session, "q.help_same_duration").to_s
      different_groups = answer_value(session, "q.help_different_groups").to_s

      if different_groups == "yes"
        {
          value: "mixed",
          label: "A combination of both",
          explanation: "Because different groups follow different arrangements, mixed scheduling lets each group keep its own pattern without forcing one model on the whole school."
        }
      elsif same_times == "no" || same_duration == "no"
        {
          value: "flexible",
          label: "Flexible lesson times",
          explanation: "Because lesson times or lengths often change, flexible teaching windows fit better than a fixed numbered-period day."
        }
      else
        {
          value: "structured",
          label: "Regular teaching periods",
          explanation: "Because lessons usually start and finish at set times with similar lengths, regular periods are the clearest fit."
        }
      end
    end

    def next_question_key(session, after: nil)
      after ||= session.current_question
      sequence(session).each_cons(2) do |a, b|
        return b if a == after.to_s
      end
      "q.review"
    end

    def previous_question_key(session, before: nil)
      before ||= session.current_question
      sequence(session).each_cons(2) do |a, b|
        return a if b == before.to_s
      end
      sequence(session).first
    end

    def sequence(session)
      keys = QuestionCatalogue::QUESTIONS.map(&:key)
      keys.reject { |key| skip?(session, key) }
    end

    def skip?(session, key)
      q = QuestionCatalogue.fetch(key)
      case q.skip_when
      when :flexible_approach then approach_for(session) == "flexible"
      when :structured_only then approach_for(session) == "structured"
      when :single_operating_day then Array(answer_value(session, "q.operating_days")).size <= 1
      when :no_prior_routine then !prior_routine?(session)
      when :single_scope then single_scope?(session)
      when :no_meaningful_free_time then !meaningful_free_time?(session)
      when :flexible_only_skip_optional then false
      when :not_unsure_approach then answer_value(session, "q.approach").to_s != "unsure"
      else false
      end
    rescue KeyError
      false
    end

    def answer!(session, question:, value:, provenance: "confirmed", expected_updated_at: nil)
      normalized = normalize_answer(session, question, value)
      findings = validate_answer(session, question, normalized)
      if findings.any?(&:error?)
        raise AnswerInvalid.new(findings.first.message, findings: findings, question: question, value: normalized)
      end

      SchedulingSetupSession.transaction do
        locked = SchedulingSetupSession.lock.find(session.id)
        raise SetupSessionService::StaleSubmission, "session is not editable" unless locked.status == "in_progress"
        if expected_updated_at && locked.updated_at.to_i != Time.zone.parse(expected_updated_at.to_s).to_i
          raise SetupSessionService::StaleSubmission, "stale draft submission"
        end

        apply_side_effects!(locked, question, normalized)
        locked.write_answer!(question, normalized, provenance: provenance)
        advance = next_question_key(locked, after: question)
        locked.update!(current_question: advance)
        locked
      end
    end

    def validate_answer(session, question, value)
      answers = merged_answers(session)
      AnswerValidator.new(school: @school, session: session).validate(question, value, answers: answers)
    end

    # Safe recovery: return the administrator to the earliest invalid confirmed answer
    # without deleting other legitimate answers.
    def ensure_draft_integrity!(session)
      answers = merged_answers(session)
      validator = AnswerValidator.new(school: @school, session: session)
      sequence(session).each do |key|
        next unless answers.key?(key)

        findings = validator.validate(key, answers[key], answers: answers)
        next if findings.none?(&:error?)

        if session.current_question != key
          session.update!(current_question: key)
        end
        return { repaired: true, question: key, findings: findings }
      end
      { repaired: false, question: session.current_question, findings: [] }
    end

    class AnswerInvalid < ArgumentError
      attr_reader :findings, :question, :value

      def initialize(message, findings:, question:, value:)
        super(message)
        @findings = findings
        @question = question
        @value = value
      end
    end

    def go_back!(session)
      prev = previous_question_key(session)
      session.update!(current_question: prev)
      session
    end

    def jump_to!(session, question)
      raise ArgumentError, "unknown question" unless QuestionCatalogue.known?(question)
      session.update!(current_question: question.to_s)
      session
    end

    def preview(session, overrides: {})
      answers = merged_answers(session, overrides)
      empty = empty_composition
      context = progressive_context(session, answers)
      progress = week_progress(session, provisional_operating: Array(answers["q.operating_days"]).map(&:to_i), provisional_group: Array(answers["q.group_weekdays"]).map(&:to_i))
      validator = AnswerValidator.new(school: @school, session: session)

      opens = dig_time(answers, "q.opens_closes", "opens_at")
      closes = dig_time(answers, "q.opens_closes", "closes_at")
      window_findings = []
      # Incomplete single-sided hours are a legitimate progressive state — only
      # reject when both sides are present and the window is invalid.
      if opens.present? && closes.present?
        window_findings = validator.window_error(opens, closes, subject: "School") || []
      end

      if window_findings.any?
        return {
          composition: empty,
          free_time: FreeTimeAdvisor::Result.new(free_intervals: [], suggestions: [], findings: []),
          allocation: {},
          week_progress: progress,
          findings: window_findings,
          preview_state: "invalid",
          window: nil,
          context: context,
          guidance: []
        }
      end

      unless previewable?(answers)
        return {
          composition: empty,
          free_time: FreeTimeAdvisor::Result.new(free_intervals: [], suggestions: [], findings: []),
          allocation: {},
          week_progress: progress,
          findings: [],
          preview_state: context[:items].any? ? "context" : "empty",
          window: nil,
          context: context,
          guidance: hours_guidance(opens, closes)
        }
      end

      approach = resolved_preview_approach(answers)
      fixed = build_fixed_activities(answers)
      relative = build_relative_activities(answers)
      windows = Array(answers["q.flexible_windows"]).map { |w| w.is_a?(Hash) ? w.symbolize_keys : w }
      teaching_starts = dig_time(answers, "q.teaching_bounds", "starts_at")
      teaching_ends = dig_time(answers, "q.teaching_bounds", "ends_at")
      duration = ordinary_minutes(answers)
      transition = transition_minutes(answers)
      period_count = dig_nested(answers, "q.teaching_bounds", "period_count") || dig_nested(answers, "q.period_count_or_end", "period_count")

      can_compose = windows.any? || (teaching_starts.present? && (teaching_ends.present? || period_count.present?)) || fixed.any?
      valid_hours = opens.present? && closes.present? && validator.valid_window?(opens, closes)

      composed = if can_compose
        DayComposer.new(
          approach: approach == "flexible" ? "flexible" : "structured",
          opens_at: valid_hours ? opens : nil,
          closes_at: valid_hours ? closes : nil,
          teaching_starts_at: teaching_starts || (valid_hours ? opens : nil) || "08:00",
          teaching_ends_at: teaching_ends,
          ordinary_lesson_minutes: duration || 40,
          transition_minutes: transition,
          desired_period_count: period_count,
          fixed_activities: fixed,
          relative_activities: relative,
          flexible_windows: windows
        ).call
      elsif valid_hours
        hours_only_composition(opens, closes)
      else
        empty
      end

      # Legacy questionnaire answers may still mention structural combines. Core no longer
      # materialises them — extended subject lessons are a Timetable responsibility.
      if answers["q.double_periods"].is_a?(Hash) && answers["q.double_periods"]["mode"] == "combine"
        composed = DayComposer::Result.new(
          intervals: composed.intervals,
          findings: composed.findings + [
            Finding.new(
              code: "combined_units_deferred_to_timetable",
              severity: "info",
              message: "Combined teaching periods are arranged in Timetable, not Daily Schedules."
            )
          ],
          free_time: composed.free_time,
          teaching_blocks: composed.teaching_blocks
        )
      end

      window_start = (valid_hours ? opens : nil) || teaching_starts || composed.intervals.map { |i| i[:starts_at_local] }.compact.min
      window_end = (valid_hours ? closes : nil) || teaching_ends || composed.intervals.map { |i| i[:ends_at_local] }.compact.max

      free = if window_start.present? && window_end.present? && validator.valid_window?(window_start, window_end)
        FreeTimeAdvisor.new(
          intervals: composed.intervals,
          opens_at: window_start,
          closes_at: window_end,
          ordinary_lesson_minutes: composed.teaching_blocks.first&.dig(:duration_minutes) || duration || 40,
          transition_minutes: transition
        ).call
      else
        FreeTimeAdvisor::Result.new(free_intervals: [], suggestions: [], findings: [])
      end

      {
        composition: composed,
        free_time: free,
        allocation: allocation_breakdown(
          composed,
          free,
          window_start: window_start,
          window_end: window_end,
          free_confirmed: answers["q.free_time"].present? || Array(free.free_intervals).none? { |g| g[:duration_minutes].to_i >= 15 }
        ),
        week_progress: progress,
        findings: composed.findings + free.findings,
        preview_state: composed.intervals.any? ? "live" : (context[:items].any? ? "context" : "empty"),
        window: window_start && window_end ? { starts_at: window_start, ends_at: window_end } : nil,
        context: context,
        guidance: hours_guidance(opens, closes) + free.suggestions.first(2)
      }
    end

    def progressive_context(session, answers)
      items = []
      approach = answers["q.approach"].to_s
      if approach.present?
        items << { label: "Approach", value: approach_label(approach) }
      end
      scope = answers["q.scope"]
      if scope.is_a?(Hash)
        level_ids = Array(scope["education_level_ids"]).reject(&:blank?)
        if level_ids.any?
          names = @school.education_levels.where(id: level_ids).order(:position, :name).pluck(:name)
          items << { label: "Levels", value: names.join(", ") }
        elsif ActiveModel::Type::Boolean.new.cast(scope["all_levels"])
          items << { label: "Levels", value: "All education levels" }
        end
        if scope["campus_id"].present?
          campus = @school.campuses.find_by(id: scope["campus_id"])
          items << { label: "Campus", value: campus&.display_name || "Selected campus" }
        end
      end
      operating = Array(answers["q.operating_days"]).map(&:to_i)
      items << { label: "Operating days", value: operating.map { |d| WEEKDAY_LABELS[d] }.join(", ") } if operating.any?
      group = Array(answers["q.group_weekdays"]).map(&:to_i)
      items << { label: "This routine", value: group.map { |d| WEEKDAY_LABELS[d] }.join(", ") } if group.any?
      name = answers["q.routine_name"].to_s
      items << { label: "Name", value: name } if name.present?
      opens = dig_time(answers, "q.opens_closes", "opens_at")
      closes = dig_time(answers, "q.opens_closes", "closes_at")
      if opens.present? && closes.present? && AnswerValidator.new(school: @school).valid_window?(opens, closes)
        minutes = TimeMath.duration_minutes(opens, closes)
        items << { label: "School opens", value: opens }
        items << { label: "School closes", value: closes }
        items << { label: "Open for", value: human_duration(minutes) }
      end
      { items: items }
    end

    def hours_guidance(opens, closes)
      return [] unless opens.present? && closes.present?
      return [] unless AnswerValidator.new(school: @school).valid_window?(opens, closes)

      minutes = TimeMath.duration_minutes(opens, closes)
      [
        Finding.new(
          code: "operating_duration",
          severity: "suggestion",
          message: "Your school is open for #{human_duration(minutes)}.",
          details: { opens_at: opens, closes_at: closes, minutes: minutes }
        )
      ]
    end

    def hours_only_composition(opens, closes)
      DayComposer::Result.new(
        intervals: [
          {
            classification: "arrival",
            label: "School opens",
            starts_at_local: opens,
            ends_at_local: opens,
            duration_minutes: 0,
            placement_rule: "fixed",
            provenance: "confirmed"
          },
          {
            classification: "dismissal",
            label: "School closes",
            starts_at_local: closes,
            ends_at_local: closes,
            duration_minutes: 0,
            placement_rule: "fixed",
            provenance: "confirmed"
          }
        ],
        findings: [],
        free_time: [],
        teaching_blocks: []
      )
    end

    def human_duration(minutes)
      hours = minutes / 60
      mins = minutes % 60
      return "#{minutes} minutes" if hours.zero?
      return "#{hours} #{"hour".pluralize(hours)}" if mins.zero?

      "#{hours} #{"hour".pluralize(hours)} #{mins} minutes"
    end

    def approach_label(value)
      {
        "structured" => "Regular teaching periods",
        "flexible" => "Flexible lesson times",
        "mixed" => "Mixed arrangements",
        "unsure" => "Still deciding"
      }.fetch(value.to_s, value.to_s.humanize)
    end

    def week_progress(session, provisional_operating: nil, provisional_group: nil)
      operating = Array(provisional_operating.nil? ? answer_value(session, "q.operating_days") : provisional_operating).map(&:to_i)
      current_group = Array(provisional_group.nil? ? answer_value(session, "q.group_weekdays") : provisional_group).map(&:to_i)
      current_group = operating if current_group.empty? && operating.size == 1
      completed = Array(session.metadata["completed_day_groups"]).map { |g| Array(g).map(&:to_i) }
      covered = completed.flatten.uniq
      outstanding = operating - covered - current_group

      {
        operating: operating,
        current_group: current_group,
        completed_groups: completed,
        covered: covered,
        outstanding: outstanding,
        provisional: provisional_operating.present? || provisional_group.present?,
        labels: WEEKDAY_LABELS
      }
    end

    def suggested_routine_name(session)
      group = Array(answer_value(session, "q.group_weekdays")).map(&:to_i)
      group = Array(answer_value(session, "q.operating_days")).map(&:to_i) if group.empty?
      if group == [ 5 ]
        "Friday — Short day"
      elsif group.size >= 4
        "Regular school day"
      elsif group.any?
        "#{WEEKDAY_LABELS[group.first]} school day"
      else
        "Regular school day"
      end
    end

    def confirm_current_group!(session)
      preview = preview(session)
      raise ArgumentError, "fix first" if preview[:findings].any?(&:error?)

      answers = merged_answers(session)
      approach = case approach_for(session)
                 when "flexible" then "flexible"
                 when "mixed_segment" then "structured"
                 else "structured"
                 end

      SchedulingRoutine.transaction do
        routine = SchedulingRoutine.create!(
          organisation_id: @school.organisation_id,
          school: @school,
          name: answers["q.routine_name"].presence || suggested_routine_name(session),
          status: "draft",
          approach: approach,
          timezone: @school.timezone,
          opens_at_local: dig_time(answers, "q.opens_closes", "opens_at"),
          closes_at_local: dig_time(answers, "q.opens_closes", "closes_at"),
          teaching_starts_at_local: dig_time(answers, "q.teaching_bounds", "starts_at"),
          teaching_ends_at_local: dig_time(answers, "q.teaching_bounds", "ends_at"),
          arrival_starts_at_local: dig_nested(answers, "q.arrival_dismissal", "arrival_starts_at"),
          arrival_ends_at_local: dig_nested(answers, "q.arrival_dismissal", "arrival_ends_at"),
          dismissal_starts_at_local: dig_nested(answers, "q.arrival_dismissal", "dismissal_starts_at"),
          dismissal_ends_at_local: dig_nested(answers, "q.arrival_dismissal", "dismissal_ends_at"),
          ordinary_lesson_minutes: ordinary_minutes(answers) || 40,
          transition_minutes: transition_minutes(answers),
          metadata: {
            "setup_session_id" => session.id,
            "scope" => answers["q.scope"]
          }
        )

        preview[:composition].intervals.each_with_index do |row, idx|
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
            position: idx,
            provenance: row[:provenance] || "derived"
          )
        end

        weekdays = Array(answer_value(session, "q.group_weekdays")).presence || Array(answer_value(session, "q.operating_days"))
        scope = answers["q.scope"].is_a?(Hash) ? answers["q.scope"] : {}
        Array(scope["education_level_ids"]).presence&.each do |level_id|
          routine.assignments.create!(
            organisation_id: @school.organisation_id,
            school: @school,
            campus_id: scope["campus_id"].presence,
            education_level_id: level_id,
            class_section_id: nil,
            shift_key: scope["shift_key"].presence,
            weekdays: weekdays.map(&:to_i),
            status: "active",
            priority: 100
          )
        end
        if Array(scope["education_level_ids"]).blank?
          routine.assignments.create!(
            organisation_id: @school.organisation_id,
            school: @school,
            campus_id: scope["campus_id"].presence,
            class_section_id: Array(scope["class_section_ids"]).first.presence,
            shift_key: scope["shift_key"].presence,
            weekdays: weekdays.map(&:to_i),
            status: "active",
            priority: 100
          )
        end

        routine = RoutineLifecycle.new(routine: routine, actor: @actor).confirm!

        meta = session.metadata.deep_dup
        completed = Array(meta["completed_day_groups"])
        completed << weekdays.map(&:to_i)
        meta["completed_day_groups"] = completed
        meta["confirmed_routine_ids"] = Array(meta["confirmed_routine_ids"]) + [ routine.id ]
        meta["last_confirmed_routine_id"] = routine.id
        session.update!(metadata: meta, active_routine_id: routine.id)

        outstanding = week_progress(session)[:outstanding]
        if outstanding.any?
          # Auto-progress to next day group — ask reuse first
          session.write_answer!("q.group_weekdays", outstanding, provenance: "suggested")
          session.write_answer!("q.routine_name", suggested_name_for(outstanding), provenance: "suggested")
          session.update!(current_question: prior_routine?(session) ? "q.reuse_or_new" : "q.routine_name")
          { status: "continue", routine: routine.reload, outstanding: outstanding }
        else
          session.update!(status: "completed", current_question: "q.confirm")
          { status: "complete", routine: routine.reload, outstanding: [] }
        end
      end
    end

    def allocation_breakdown(composed, free, window_start: nil, window_end: nil, free_confirmed: false)
      intervals = composed.intervals
      teaching = intervals.select { |i| i[:classification].to_s.in?(%w[ordinary_teaching flexible_teaching]) }.sum { |i| i[:duration_minutes].to_i }
      teaching = intervals.select { |i| i[:classification] == "ordinary_teaching" }.sum { |i|
        i.dig(:merged_block, "instructional_minutes") || i[:duration_minutes].to_i
      } if intervals.any? { |i| i[:classification] == "ordinary_teaching" }

      activities = intervals.select { |i| i[:classification].to_s.in?(%w[assembly registration custom protected_non_teaching arrival dismissal independent_study]) }.sum { |i| i[:duration_minutes].to_i }
      breaks = intervals.select { |i| i[:classification] == "break" }.sum { |i| i[:duration_minutes].to_i }
      meals = intervals.select { |i| i[:classification] == "meal" }.sum { |i| i[:duration_minutes].to_i }
      transitions = intervals.select { |i| i[:classification] == "transition" }.sum { |i| i[:duration_minutes].to_i }
      gap_minutes = Array(free.free_intervals).sum { |i| i[:duration_minutes].to_i }

      breakdown = {
        "teaching" => teaching,
        "activities" => activities,
        "breaks" => breaks,
        "meals" => meals,
        "transitions" => transitions,
        "free" => free_confirmed ? gap_minutes : 0,
        "unconfigured" => free_confirmed ? 0 : gap_minutes
      }

      if window_start.present? && window_end.present?
        window_total = TimeMath.duration_minutes(window_start, window_end)
        accounted = breakdown.values_at("teaching", "activities", "breaks", "meals", "transitions", "free", "unconfigured").sum
        breakdown["window_minutes"] = window_total
        remainder = window_total - accounted
        breakdown["unconfigured"] = breakdown["unconfigured"].to_i + remainder if remainder.positive?
      end

      breakdown
    end

    def previewable?(answers)
      approach = answers["q.approach"].to_s
      return false if approach.blank?
      return false if approach == "unsure" && answers["q.approach_recommend"].blank?

      teaching_starts = dig_time(answers, "q.teaching_bounds", "starts_at")
      teaching_ends = dig_time(answers, "q.teaching_bounds", "ends_at")
      period_count = dig_nested(answers, "q.teaching_bounds", "period_count") || dig_nested(answers, "q.period_count_or_end", "period_count")
      opens = dig_time(answers, "q.opens_closes", "opens_at")
      closes = dig_time(answers, "q.opens_closes", "closes_at")
      windows = Array(answers["q.flexible_windows"])
      fixed = build_fixed_activities(answers)

      return true if windows.any?
      return true if teaching_starts.present? && (teaching_ends.present? || period_count.present?)
      return true if opens.present? && closes.present?
      return true if fixed.any?

      false
    end

    def resolved_preview_approach(answers)
      raw = answers["q.approach"].to_s
      if raw == "unsure"
        chosen = answers["q.approach_recommend"].to_s
        return chosen if chosen.in?(%w[structured flexible mixed])
      end
      return "flexible" if raw == "flexible"
      return "structured" if raw.in?(%w[structured mixed])

      "structured"
    end

    def empty_composition
      DayComposer::Result.new(intervals: [], findings: [], free_time: [], teaching_blocks: [])
    end

    private

    def ensure_metadata!(session)
      meta = session.metadata.presence || {}
      return if meta["contract"].present?

      session.update!(metadata: meta.merge("contract" => "ed2-07s.1", "completed_day_groups" => [], "confirmed_routine_ids" => []))
    end

    def prior_routine?(session)
      session.metadata["last_confirmed_routine_id"].present? || SchedulingRoutine.active.for_school(@school).exists?
    end

    def single_scope?(_session)
      campuses = @school.campuses.count
      levels = @school.education_levels.where(status: "active").count
      campuses <= 1 && levels <= 1
    end

    def meaningful_free_time?(session)
      preview = preview(session)
      preview[:free_time].free_intervals.any? { |g| g[:duration_minutes].to_i >= 15 && g[:kind] == "genuine_free" }
    rescue StandardError
      false
    end

    def merged_answers(session, overrides = {})
      base = session.answers.transform_values { |v| v.is_a?(Hash) ? v["value"] : v }
      base.merge(overrides.stringify_keys)
    end

    def normalize_answer(session, question, value)
      case question.to_s
      when "q.approach", "q.help_same_times", "q.help_same_duration", "q.help_different_groups"
        raise ArgumentError, "Please choose an answer to continue." if value.blank?
        value.to_s
      when "q.approach_recommend"
        raise ArgumentError, "Please choose an approach to continue." if value.blank?
        raise ArgumentError, "Choose regular periods, flexible times, or a combination." unless value.to_s.in?(%w[structured flexible mixed])
        value.to_s
      when "q.operating_days", "q.group_weekdays"
        days = Array(value).flatten.map(&:to_i).uniq.sort
        raise ArgumentError, "Please choose at least one day." if days.empty?
        days
      when "q.ordinary_duration"
        if value.is_a?(Hash)
          { "minutes" => value["minutes"].to_i.nonzero? || value[:minutes].to_i }
        else
          value.to_s == "custom" ? { "minutes" => 40 } : { "minutes" => value.to_i }
        end
      when "q.transition"
        if value.is_a?(Hash)
          { "minutes" => value["minutes"].to_i }
        else
          value.to_s == "custom" ? { "minutes" => 5 } : { "minutes" => value.to_i }
        end
      when "q.routine_name"
        value.to_s.strip.presence || suggested_routine_name(session)
      else
        value
      end
    end

    def apply_side_effects!(session, question, value)
      case question.to_s
      when "q.operating_days"
        if Array(value).size == 1
          session.write_answer!("q.group_weekdays", value, provenance: "derived")
        end
      when "q.reuse_or_new"
        if value.to_s.in?(%w[exact with_changes]) && session.metadata["last_confirmed_routine_id"].present?
          copy_from_routine!(session, session.metadata["last_confirmed_routine_id"], exact: value.to_s == "exact")
        end
      when "q.approach_recommend"
        # Keep unsure trail for audit, but set operational approach for later questions.
        session.write_answer!("q.approach_resolved", value.to_s, provenance: "confirmed")
      when "q.approach"
        true
      end
    end

    def copy_from_routine!(session, routine_id, exact:)
      routine = SchedulingRoutine.for_school(@school).find(routine_id)
      session.write_answer!("q.opens_closes", {
        "opens_at" => routine.opens_at_local,
        "closes_at" => routine.closes_at_local
      }, provenance: "reused")
      session.write_answer!("q.teaching_bounds", {
        "starts_at" => routine.teaching_starts_at_local,
        "ends_at" => routine.teaching_ends_at_local
      }, provenance: "reused")
      session.write_answer!("q.ordinary_duration", { "minutes" => routine.ordinary_lesson_minutes }, provenance: "reused")
      session.write_answer!("q.transition", { "minutes" => routine.transition_minutes }, provenance: "reused")

      fixed = routine.intervals.where(placement_rule: "fixed").where.not(classification: %w[ordinary_teaching flexible_teaching unallocated]).map do |i|
        {
          "starts_at" => i.starts_at_local,
          "ends_at" => i.ends_at_local,
          "classification" => i.classification,
          "label" => i.label,
          "duration_minutes" => i.duration_minutes
        }
      end
      session.write_answer!("q.breaks_meals", { "items" => fixed }, provenance: "reused") unless exact == false && fixed.empty?
      session.write_answer!("q.fixed_activities", fixed, provenance: "reused")

      relative = routine.intervals.where(placement_rule: "relative_after_period").map do |i|
        {
          "after_period" => i.placement_payload["after_period"],
          "duration_minutes" => i.duration_minutes,
          "classification" => i.classification,
          "label" => i.label
        }
      end
      session.write_answer!("q.relative_activities", relative, provenance: "reused") if relative.any?
    end

    def build_fixed_activities(answers)
      items = []
      morning = answers["q.morning_activities"]
      if morning.is_a?(Hash)
        Array(morning["items"]).each { |i| items << activity_hash(i) }
      end
      breaks = answers["q.breaks_meals"]
      if breaks.is_a?(Hash)
        Array(breaks["items"]).each do |i|
          next if i["placement"] == "after_period"
          items << activity_hash(i)
        end
      end
      Array(answers["q.fixed_activities"]).each { |i| items << activity_hash(i) }
      closing = answers["q.closing_activities"]
      if closing.is_a?(Hash)
        Array(closing["items"]).each { |i| items << activity_hash(i) }
      end
      items.compact
    end

    def build_relative_activities(answers)
      items = []
      breaks = answers["q.breaks_meals"]
      if breaks.is_a?(Hash)
        Array(breaks["items"]).each do |i|
          next unless i["placement"] == "after_period" || i[:placement] == "after_period"
          items << {
            after_period: (i["after_period"] || i[:after_period]).to_i,
            duration_minutes: (i["duration_minutes"] || i[:duration_minutes]).to_i,
            classification: i["classification"] || i[:classification] || "break",
            label: i["label"] || i[:label] || "Break"
          }
        end
      end
      Array(answers["q.relative_activities"]).each do |i|
        items << {
          after_period: (i["after_period"] || i[:after_period]).to_i,
          duration_minutes: (i["duration_minutes"] || i[:duration_minutes]).to_i,
          classification: i["classification"] || i[:classification] || "break",
          label: i["label"] || i[:label] || "Break"
        }
      end
      items
    end

    def activity_hash(i)
      i = i.stringify_keys if i.respond_to?(:stringify_keys)
      {
        starts_at: i["starts_at"] || i["starts_at_local"],
        ends_at: i["ends_at"] || i["ends_at_local"],
        classification: i["classification"] || "custom",
        label: i["label"] || "Activity",
        duration_minutes: i["duration_minutes"]
      }
    end

    def dig_time(answers, key, field)
      dig_nested(answers, key, field)
    end

    def dig_nested(answers, key, field)
      val = answers[key]
      return val[field] if val.is_a?(Hash)
      return val[field.to_sym] if val.is_a?(Hash)

      nil
    end

    def ordinary_minutes(answers)
      d = answers["q.ordinary_duration"]
      if d.is_a?(Hash)
        minutes = (d["minutes"] || d[:minutes]).to_i
        return minutes if minutes.positive?
        return nil
      end
      return d.to_i if d.present? && d.to_i.positive?

      nil
    end

    def transition_minutes(answers)
      t = answers["q.transition"]
      return t["minutes"].to_i if t.is_a?(Hash)
      return t.to_i if t.present?

      0
    end

    def suggested_name_for(days)
      days = Array(days).map(&:to_i)
      return "Friday — Short day" if days == [ 5 ]
      return "#{WEEKDAY_LABELS[days.first]} school day" if days.size == 1

      "School day"
    end
  end
end
