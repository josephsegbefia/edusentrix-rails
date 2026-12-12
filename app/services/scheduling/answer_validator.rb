# frozen_string_literal: true

module Scheduling
  # Authoritative validation for adaptive School week answers.
  # Returns Findings — does not call TimeMath.remaining with invalid windows.
  class AnswerValidator
    def initialize(school:, session: nil)
      @school = school
      @session = session
    end

    def validate(question, value, answers: {})
      case question.to_s
      when "q.approach" then presence(value, "Please choose how your school organizes lessons.")
      when "q.help_same_times", "q.help_same_duration", "q.help_different_groups"
        presence(value, "Please choose an answer to continue.")
      when "q.approach_recommend"
        choice(value, %w[structured flexible mixed], "Choose regular periods, flexible times, or a combination.")
      when "q.scope" then validate_scope(value)
      when "q.operating_days" then validate_days(value, "Please choose at least one operating day.")
      when "q.group_weekdays" then validate_group_days(value, answers)
      when "q.routine_name" then validate_name(value)
      when "q.opens_closes" then validate_opens_closes(value)
      when "q.arrival_dismissal" then validate_arrival_dismissal(value, answers)
      when "q.teaching_bounds" then validate_teaching_bounds(value, answers)
      when "q.ordinary_duration" then validate_duration(value, "lesson")
      when "q.transition" then validate_duration(value, "transition", allow_zero: true)
      when "q.morning_activities", "q.closing_activities" then validate_activity_list(value)
      when "q.breaks_meals" then validate_breaks_meals(value)
      when "q.flexible_windows" then validate_flexible_windows(value)
      when "q.double_periods" then ok
      when "q.free_time" then ok
      when "q.reuse_or_new" then presence(value, "Please choose how to set up this school day.")
      else
        ok
      end
    end

    def valid_window?(starts_at, ends_at)
      return false unless TimeMath.valid_hhmm?(starts_at.to_s) && TimeMath.valid_hhmm?(ends_at.to_s)

      TimeMath.parse_minutes(ends_at.to_s) > TimeMath.parse_minutes(starts_at.to_s)
    rescue ArgumentError
      false
    end

    def window_error(starts_at, ends_at, subject: "School")
      return finding("missing_times", "Enter both opening and closing times.") if starts_at.blank? || ends_at.blank?
      return finding("invalid_time_format", "Use times like 06:30.") unless TimeMath.valid_hhmm?(starts_at.to_s) && TimeMath.valid_hhmm?(ends_at.to_s)

      if TimeMath.parse_minutes(ends_at.to_s) == TimeMath.parse_minutes(starts_at.to_s)
        return finding("zero_duration_window", "#{subject}: choose different start and end times.")
      end
      if TimeMath.parse_minutes(ends_at.to_s) < TimeMath.parse_minutes(starts_at.to_s)
        return finding("invalid_window_order", "#{subject}: the end time must be later than the start time.")
      end

      nil
    rescue ArgumentError
      finding("invalid_time_format", "Use times like 06:30.")
    end

    private

    def ok
      []
    end

    def finding(code, message, details: {})
      [ Finding.new(code: code, severity: "error", message: message, details: details) ]
    end

    def presence(value, message)
      value.blank? ? finding("required", message) : ok
    end

    def choice(value, allowed, message)
      allowed.include?(value.to_s) ? ok : finding("invalid_choice", message)
    end

    def validate_scope(value)
      hash = value.is_a?(Hash) ? value.stringify_keys : {}
      level_ids = Array(hash["education_level_ids"]).reject(&:blank?)
      all_flag = ActiveModel::Type::Boolean.new.cast(hash["all_levels"])
      return finding("scope_required", "Choose which education levels follow this routine, or select all levels.") if level_ids.empty? && !all_flag && @school.education_levels.active.count > 1

      ok
    end

    def validate_days(value, message)
      days = Array(value).flatten.map(&:to_i).uniq
      return finding("days_required", message) if days.empty?
      return finding("invalid_weekday", "Weekdays must be between Sunday and Saturday.") unless days.all? { |d| d.between?(0, 6) }

      ok
    end

    def validate_group_days(value, answers)
      findings = validate_days(value, "Select the days that share this routine.")
      return findings if findings.any?

      operating = Array(answers["q.operating_days"]).map(&:to_i)
      group = Array(value).flatten.map(&:to_i)
      extra = group - operating
      return finding("group_outside_operating", "Only selected operating days can share this routine.", details: { extra: extra }) if extra.any?

      ok
    end

    def validate_name(value)
      name = value.to_s.strip
      return finding("name_required", "Give this school day a name.") if name.blank?
      return finding("name_too_long", "Keep the name under 80 characters.") if name.length > 80

      ok
    end

    def validate_opens_closes(value)
      hash = value.is_a?(Hash) ? value.stringify_keys : {}
      window_error(hash["opens_at"], hash["closes_at"], subject: "School") || ok
    end

    def validate_arrival_dismissal(value, answers)
      hash = value.is_a?(Hash) ? value.stringify_keys : {}
      findings = []
      if hash["arrival_starts_at"].present? && hash["arrival_ends_at"].present?
        findings.concat(window_error(hash["arrival_starts_at"], hash["arrival_ends_at"], subject: "Arrival") || [])
      end
      if hash["dismissal_starts_at"].present? && hash["dismissal_ends_at"].present?
        findings.concat(window_error(hash["dismissal_starts_at"], hash["dismissal_ends_at"], subject: "Dismissal") || [])
      end
      opens = answers.dig("q.opens_closes", "opens_at") || answers.dig("q.opens_closes")&.dig("opens_at")
      closes = answers.dig("q.opens_closes", "closes_at") || answers.dig("q.opens_closes")&.dig("closes_at")
      if opens.present? && hash["arrival_starts_at"].present? && TimeMath.valid_hhmm?(opens) && TimeMath.valid_hhmm?(hash["arrival_starts_at"].to_s)
        if TimeMath.parse_minutes(hash["arrival_starts_at"]) < TimeMath.parse_minutes(opens)
          findings.concat(finding("arrival_before_open", "Students cannot arrive before the school opens."))
        end
      end
      if closes.present? && hash["dismissal_ends_at"].present? && TimeMath.valid_hhmm?(closes) && TimeMath.valid_hhmm?(hash["dismissal_ends_at"].to_s)
        if TimeMath.parse_minutes(hash["dismissal_ends_at"]) > TimeMath.parse_minutes(closes)
          findings.concat(finding("dismissal_after_close", "Dismissal should finish before the school closes."))
        end
      end
      findings
    end

    def validate_teaching_bounds(value, _answers)
      hash = value.is_a?(Hash) ? value.stringify_keys : {}
      starts = hash["starts_at"]
      ends = hash["ends_at"]
      return finding("teaching_start_required", "Enter when lessons begin.") if starts.blank?
      return finding("invalid_time_format", "Use times like 08:00.") unless TimeMath.valid_hhmm?(starts.to_s)
      if ends.present?
        err = window_error(starts, ends, subject: "Lessons")
        return err if err
      elsif hash["period_count"].blank?
        return finding("teaching_end_or_count", "Enter when lessons finish or how many periods you need.")
      end
      ok
    end

    def validate_duration(value, label, allow_zero: false)
      minutes = value.is_a?(Hash) ? value["minutes"].to_i : value.to_i
      return finding("duration_required", "Enter a #{label} duration.") if minutes.negative? || (!allow_zero && minutes <= 0)
      return finding("duration_too_long", "Keep the #{label} duration under 3 hours.") if minutes > 180

      ok
    end

    def validate_activity_list(value)
      hash = value.is_a?(Hash) ? value.stringify_keys : {}
      items = Array(hash["items"])
      return ok if items.empty?

      items.flat_map do |item|
        row = item.stringify_keys
        next [] if row["starts_at"].blank? && row["ends_at"].blank?
        next finding("activity_time_format", "Use valid times for #{row['label'].presence || 'each activity'}.") unless TimeMath.valid_hhmm?(row["starts_at"].to_s) && TimeMath.valid_hhmm?(row["ends_at"].to_s)

        window_error(row["starts_at"], row["ends_at"], subject: row["label"].presence || "Activity") || []
      end
    end

    def validate_breaks_meals(value)
      validate_activity_list(value)
    end

    def validate_flexible_windows(value)
      windows = value.is_a?(Array) ? value : Array(value.is_a?(Hash) ? value["windows"] : value)
      return finding("windows_required", "Add at least one teaching window.") if windows.empty?

      windows.flat_map do |window|
        row = window.stringify_keys
        window_error(row["starts_at"], row["ends_at"], subject: row["label"].presence || "Teaching window") || []
      end
    end
  end
end
