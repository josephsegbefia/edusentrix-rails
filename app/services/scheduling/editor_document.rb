# frozen_string_literal: true

module Scheduling
  # Provisional visual editor state for ED2-07S-R1.
  # Stored in SchedulingSetupSession.metadata["document"] or Routine.metadata["editor_document"].
  class EditorDocument
    ACTIVITY_TYPES = %w[
      assembly break meal registration worship sports reading arrival dismissal custom
    ].freeze

    DEFAULTS = {
      "name" => "Daily schedule",
      "approach" => "structured",
      "all_levels" => false,
      "campus_id" => nil,
      "education_level_ids" => [],
      "class_section_ids" => [],
      "operating_days" => [ 1, 2, 3, 4, 5 ],
      "weekdays" => [ 1, 2, 3, 4, 5 ],
      "opens_at" => nil,
      "closes_at" => nil,
      "teaching_starts_at" => "08:00",
      "teaching_ends_at" => "14:30",
      "ordinary_lesson_minutes" => 40,
      "transition_minutes" => 0,
      "desired_period_count" => nil,
      "activities" => [],
      "flexible_windows" => [],
      "combined_units" => [],
      "period_overrides" => {},
      "source_routine_id" => nil,
      "exception_of_routine_id" => nil
    }.freeze

    def self.blank(**overrides)
      align_day_envelope(DEFAULTS.merge(overrides.stringify_keys.transform_keys(&:to_s)))
    end

    def self.from_hash(raw)
      doc = align_day_envelope(blank.merge((raw.presence || {}).deep_stringify_keys))
      # Structural double/triple periods are a Timetable concern — Core stores none.
      doc["combined_units"] = []
      doc
    end

    # Quick-create (and editor without envelope-extending activities) treat lesson
    # bounds as the school-day window. Stale opens_at/closes_at must not diverge
    # from teaching times or preview summary and allocation drift from the timeline.
    def self.align_day_envelope(document)
      doc = document.is_a?(Hash) ? document.deep_stringify_keys : DEFAULTS.dup
      starts = doc["teaching_starts_at"].presence
      ends = doc["teaching_ends_at"].presence
      activities = Array(doc["activities"]).map { |row| row.respond_to?(:stringify_keys) ? row.stringify_keys : {} }

      extends_before = activities.any? do |activity|
        activity_starts = activity["starts_at"].presence
        next false if activity_starts.blank? || starts.blank?
        next false unless TimeMath.valid_hhmm?(activity_starts.to_s) && TimeMath.valid_hhmm?(starts.to_s)

        TimeMath.parse_minutes(activity_starts) < TimeMath.parse_minutes(starts)
      end
      extends_after = activities.any? do |activity|
        activity_ends = activity["ends_at"].presence
        next false if activity_ends.blank? || ends.blank?
        next false unless TimeMath.valid_hhmm?(activity_ends.to_s) && TimeMath.valid_hhmm?(ends.to_s)

        TimeMath.parse_minutes(activity_ends) > TimeMath.parse_minutes(ends)
      end

      doc["opens_at"] = starts if starts.present? && !extends_before
      doc["closes_at"] = ends if ends.present? && !extends_after
      doc
    end

    def self.from_routine(routine)
      assignments = routine.assignments.select { |a| a.status.to_s == "active" }
      level_ids = assignments.filter_map(&:education_level_id).uniq.map(&:to_s)
      weekdays = assignments.flat_map { |a| Array(a.weekdays).map(&:to_i) }.uniq.sort
      weekdays = [ 1, 2, 3, 4, 5 ] if weekdays.empty?
      campus_id = assignments.find { |a| a.campus_id.present? }&.campus_id

      activities = routine.intervals.ordered.reject { |i|
        i.classification.to_s.in?(%w[ordinary_teaching flexible_teaching transition unallocated])
      }.map { |i|
        {
          "id" => i.id.to_s,
          "classification" => i.classification,
          "label" => i.label,
          "starts_at" => i.starts_at_local,
          "ends_at" => i.ends_at_local,
          "duration_minutes" => i.duration_minutes,
          "placement_rule" => i.placement_rule,
          "after_period" => i.placement_payload.is_a?(Hash) ? i.placement_payload["after_period"] : nil
        }
      }

      windows = routine.intervals.ordered.select { |i| i.classification == "flexible_teaching" }.map { |i|
        { "starts_at" => i.starts_at_local, "ends_at" => i.ends_at_local, "label" => i.label }
      }

      blank(
        "name" => routine.name,
        "approach" => routine.approach.to_s == "flexible" ? "flexible" : "structured",
        "campus_id" => campus_id,
        "education_level_ids" => level_ids,
        "all_levels" => level_ids.empty? && campus_id.blank?,
        "operating_days" => weekdays,
        "weekdays" => weekdays,
        "opens_at" => routine.opens_at_local,
        "closes_at" => routine.closes_at_local,
        "teaching_starts_at" => routine.teaching_starts_at_local || "08:00",
        "teaching_ends_at" => routine.teaching_ends_at_local,
        "ordinary_lesson_minutes" => routine.ordinary_lesson_minutes || 40,
        "transition_minutes" => routine.transition_minutes.to_i,
        "activities" => activities,
        "flexible_windows" => windows,
        "source_routine_id" => routine.id
      )
    end

    def self.validate(document)
      doc = from_hash(document)
      findings = []
      findings.concat(presence_finding(doc["name"], "name_required", "Give this schedule a name."))
      days = Array(doc["weekdays"]).map(&:to_i)
      findings << Finding.new(code: "days_required", severity: "error", message: "Choose at least one operating day.") if days.empty?

      level_ids = Array(doc["education_level_ids"]).reject(&:blank?)
      all_levels = ActiveModel::Type::Boolean.new.cast(doc["all_levels"])
      if level_ids.empty? && !all_levels
        findings << Finding.new(code: "scope_required", severity: "error", message: "Choose which education levels follow this schedule, or select all levels.")
      end

      starts = doc["teaching_starts_at"].presence
      ends = doc["teaching_ends_at"].presence
      if starts.blank?
        findings << Finding.new(code: "teaching_start_required", severity: "error", message: "Enter when lessons begin.")
      end

      opens = doc["opens_at"].presence || starts
      closes = doc["closes_at"].presence || ends
      if opens.present? && closes.present?
        err = AnswerValidator.new(school: nil).window_error(opens, closes, subject: "School")
        findings.concat(err) if err
      end

      if starts.present? && ends.present?
        err = AnswerValidator.new(school: nil).window_error(starts, ends, subject: "Lessons")
        findings.concat(err) if err
      end

      if doc["approach"].to_s != "flexible"
        minutes = doc["ordinary_lesson_minutes"].to_i
        if minutes <= 0 || minutes > 180
          findings << Finding.new(code: "duration_required", severity: "error", message: "Enter a lesson duration between 1 and 180 minutes.")
        end

        transition = doc["transition_minutes"].to_i
        if transition.negative? || transition > 60
          findings << Finding.new(code: "transition_invalid", severity: "error", message: "Enter time between lessons from 0 to 60 minutes.")
        end
      end

      Array(doc["activities"]).each do |raw|
        activity = raw.stringify_keys
        next if activity["starts_at"].blank? && activity["ends_at"].blank? && activity["after_period"].blank?
        if activity["starts_at"].present? && activity["ends_at"].present?
          err = AnswerValidator.new(school: nil).window_error(activity["starts_at"], activity["ends_at"], subject: activity["label"].presence || "Activity")
          findings.concat(err) if err
        end
      end

      findings
    end

    def self.composer_input(document)
      doc = from_hash(document)
      fixed = []
      relative = []
      Array(doc["activities"]).each do |raw|
        activity = raw.stringify_keys
        if activity["placement_rule"].to_s == "relative_after_period" || activity["after_period"].present?
          relative << {
            after_period: activity["after_period"].to_i,
            duration_minutes: activity["duration_minutes"].presence&.to_i || duration_of(activity),
            classification: activity["classification"].presence || "break",
            label: activity["label"].presence || "Break"
          }
        elsif activity["starts_at"].present? && activity["ends_at"].present?
          fixed << {
            starts_at: activity["starts_at"],
            ends_at: activity["ends_at"],
            classification: activity["classification"].presence || "custom",
            label: activity["label"].presence || "Activity",
            duration_minutes: activity["duration_minutes"].presence&.to_i
          }
        end
      end

      DayComposer::Input.new(
        approach: doc["approach"].to_s == "flexible" ? "flexible" : "structured",
        opens_at: doc["opens_at"].presence || doc["teaching_starts_at"],
        closes_at: doc["closes_at"].presence || doc["teaching_ends_at"],
        teaching_starts_at: doc["teaching_starts_at"].presence || "08:00",
        teaching_ends_at: doc["teaching_ends_at"],
        ordinary_lesson_minutes: doc["ordinary_lesson_minutes"].to_i.nonzero? || 40,
        transition_minutes: doc["transition_minutes"].to_i,
        desired_period_count: doc["desired_period_count"].presence&.to_i,
        fixed_activities: fixed,
        relative_activities: relative,
        flexible_windows: Array(doc["flexible_windows"]).map { |w|
          row = w.stringify_keys
          { starts_at: row["starts_at"], ends_at: row["ends_at"], label: row["label"] || "Teaching window" }
        }
      )
    end

    def self.presence_finding(value, code, message)
      value.to_s.strip.blank? ? [ Finding.new(code: code, severity: "error", message: message) ] : []
    end

    def self.duration_of(activity)
      return activity["duration_minutes"].to_i if activity["duration_minutes"].present?
      return 0 unless activity["starts_at"].present? && activity["ends_at"].present?
      return 0 unless TimeMath.valid_hhmm?(activity["starts_at"].to_s) && TimeMath.valid_hhmm?(activity["ends_at"].to_s)

      TimeMath.duration_minutes(activity["starts_at"], activity["ends_at"])
    rescue ArgumentError
      0
    end
  end
end
