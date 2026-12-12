# frozen_string_literal: true

module Scheduling
  # Converts adaptive questionnaire drafts into visual editor documents (ED2-07S-R1).
  # Never auto-activates operational routines.
  class DraftConverter
    Result = Data.define(:document, :retained_keys, :dropped_keys, :warnings, :invalid_fields)

    def initialize(school:, session:)
      @school = school
      @session = session
    end

    def call
      answers = @session.answers.transform_values { |v| v.is_a?(Hash) ? v["value"] : v }
      retained = []
      dropped = []
      warnings = []
      invalid = []

      doc = EditorDocument.blank
      if answers["q.routine_name"].present?
        doc["name"] = answers["q.routine_name"].to_s
        retained << "q.routine_name"
      end

      approach = answers["q.approach"].to_s
      if approach == "unsure"
        approach = answers["q.approach_recommend"].presence || answers["q.approach_resolved"].presence || "structured"
        retained << "q.approach_recommend" if answers["q.approach_recommend"].present?
      end
      if approach.present?
        doc["approach"] = approach == "flexible" ? "flexible" : "structured"
        retained << "q.approach"
      end

      scope = answers["q.scope"]
      if scope.is_a?(Hash)
        scope = scope.stringify_keys
        doc["campus_id"] = scope["campus_id"]
        doc["education_level_ids"] = Array(scope["education_level_ids"]).map(&:to_s)
        doc["class_section_ids"] = Array(scope["class_section_ids"]).map(&:to_s)
        doc["all_levels"] = ActiveModel::Type::Boolean.new.cast(scope["all_levels"]) || false
        retained << "q.scope"
      end

      operating = Array(answers["q.operating_days"]).map(&:to_i)
      group = Array(answers["q.group_weekdays"]).map(&:to_i)
      if group.any?
        doc["weekdays"] = group
        doc["operating_days"] = operating.presence || group
        retained << "q.group_weekdays"
        retained << "q.operating_days" if operating.any?
      elsif operating.any?
        doc["weekdays"] = operating
        doc["operating_days"] = operating
        retained << "q.operating_days"
      end

      hours = answers["q.opens_closes"]
      if hours.is_a?(Hash)
        hours = hours.stringify_keys
        doc["opens_at"] = hours["opens_at"]
        doc["closes_at"] = hours["closes_at"]
        retained << "q.opens_closes"
        unless AnswerValidator.new(school: @school).valid_window?(hours["opens_at"], hours["closes_at"])
          invalid << "opens_closes"
          warnings << "Opening and closing times need correcting before this schedule can be saved."
        end
      end

      arrival = answers["q.arrival_dismissal"]
      if arrival.is_a?(Hash)
        arrival = arrival.stringify_keys
        activities = []
        if arrival["arrival_starts_at"].present? && arrival["arrival_ends_at"].present?
          activities << {
            "id" => SecureRandom.uuid,
            "classification" => "arrival",
            "label" => "Student arrival",
            "starts_at" => arrival["arrival_starts_at"],
            "ends_at" => arrival["arrival_ends_at"],
            "placement_rule" => "fixed"
          }
        end
        if arrival["dismissal_starts_at"].present? && arrival["dismissal_ends_at"].present?
          activities << {
            "id" => SecureRandom.uuid,
            "classification" => "dismissal",
            "label" => "Dismissal",
            "starts_at" => arrival["dismissal_starts_at"],
            "ends_at" => arrival["dismissal_ends_at"],
            "placement_rule" => "fixed"
          }
        end
        doc["activities"] = Array(doc["activities"]) + activities
        retained << "q.arrival_dismissal"
      end

      %w[q.morning_activities q.closing_activities q.breaks_meals].each do |key|
        payload = answers[key]
        next unless payload.is_a?(Hash)
        items = Array(payload["items"]).map { |item|
          row = item.stringify_keys
          {
            "id" => SecureRandom.uuid,
            "classification" => row["classification"].presence || (key.include?("break") ? "break" : "custom"),
            "label" => row["label"],
            "starts_at" => row["starts_at"],
            "ends_at" => row["ends_at"],
            "duration_minutes" => row["duration_minutes"],
            "placement_rule" => row["placement"].presence || row["placement_rule"].presence || "fixed",
            "after_period" => row["after_period"]
          }
        }
        doc["activities"] = Array(doc["activities"]) + items
        retained << key
      end

      bounds = answers["q.teaching_bounds"]
      if bounds.is_a?(Hash)
        bounds = bounds.stringify_keys
        start = bounds["starts_at"].presence || bounds["teaching_starts_at"]
        finish = bounds["ends_at"].presence || bounds["teaching_ends_at"]
        doc["teaching_starts_at"] = start if start.present?
        doc["teaching_ends_at"] = finish if finish.present?
        doc["desired_period_count"] = bounds["period_count"] if bounds["period_count"].present?
        retained << "q.teaching_bounds"
      end

      duration = answers["q.ordinary_duration"]
      if duration.is_a?(Hash) && (duration["minutes"].present? || duration["value"].present?)
        doc["ordinary_lesson_minutes"] = (duration["minutes"] || duration["value"]).to_i
        retained << "q.ordinary_duration"
      elsif duration.present? && !duration.is_a?(Hash)
        doc["ordinary_lesson_minutes"] = duration.to_i
        retained << "q.ordinary_duration"
      end

      transition = answers["q.transition"]
      if transition.is_a?(Hash)
        doc["transition_minutes"] = (transition["minutes"] || transition["value"] || 0).to_i
        retained << "q.transition"
      elsif transition.present? && !transition.is_a?(Hash)
        doc["transition_minutes"] = transition.to_i
        retained << "q.transition"
      end

      windows = answers["q.flexible_windows"]
      if windows.is_a?(Array)
        doc["flexible_windows"] = windows
        retained << "q.flexible_windows"
      elsif windows.is_a?(Hash) && windows["windows"].is_a?(Array)
        doc["flexible_windows"] = windows["windows"]
        retained << "q.flexible_windows"
      end

      known = answers.keys.map(&:to_s)
      dropped = known - retained
      if dropped.any?
        warnings << "Some questionnaire answers were not mapped into the visual editor: #{dropped.join(', ')}."
      end

      Result.new(
        document: doc,
        retained_keys: retained.uniq,
        dropped_keys: dropped,
        warnings: warnings,
        invalid_fields: invalid
      )
    end
  end
end
