# frozen_string_literal: true

module Onboarding
  class Wizard
    STEPS = %w[
      school_details
      country_configuration
      institutional_structure
      main_campus
      solution_interests
      review
      welcome
    ].freeze

    # Required before provisioning. solution_interests remains optional.
    MANDATORY_STEPS = %w[
      school_details
      country_configuration
      institutional_structure
      main_campus
      review
    ].freeze

    INTEREST_KEYS = %w[timetable finance academics connect admissions attendance].freeze

    INTEREST_CATALOGUE = [
      {
        key: "timetable",
        title: "Timetable",
        description: "Scheduling and conflict management for classes and teachers.",
        icon: "calendar",
        accent: :indigo
      },
      {
        key: "finance",
        title: "Finance",
        description: "School fees, payments and collections.",
        icon: "wallet",
        accent: :emerald
      },
      {
        key: "academics",
        title: "Academics",
        description: "Assessments, grades and results.",
        icon: "graduation-cap",
        accent: :violet
      },
      {
        key: "connect",
        title: "Connect",
        description: "School communication with staff and families.",
        icon: "messages-square",
        accent: :sky
      },
      {
        key: "admissions",
        title: "Admissions",
        description: "Applications and enrolment.",
        icon: "user-plus",
        accent: :amber
      },
      {
        key: "attendance",
        title: "Attendance",
        description: "Daily attendance management.",
        icon: "calendar-check",
        accent: :rose
      }
    ].freeze

    COUNTRY_OPTIONS = [
      { value: "GH", label: "Ghana", timezones: [ { value: "Africa/Accra", label: "Accra — GMT (UTC+00:00)" } ] },
      { value: "NG", label: "Nigeria", timezones: [ { value: "Africa/Lagos", label: "Lagos — WAT (UTC+01:00)" } ] },
      { value: "KE", label: "Kenya", timezones: [ { value: "Africa/Nairobi", label: "Nairobi — EAT (UTC+03:00)" } ] }
    ].freeze

    STRUCTURE_OPTIONS = [
      {
        value: "independent",
        title: "Independent school",
        description: "One school under its own organisation. Best for most schools starting on EduSentrix.",
        icon: "school",
        accent: :violet
      },
      {
        value: "multi_school",
        title: "Multi-school organisation or school group",
        description: "You’ll create your first school now. Broader group management comes later.",
        icon: "building-2",
        accent: :indigo
      }
    ].freeze

    STEP_TITLES = {
      "school_details" => "Tell us about your school",
      "country_configuration" => "Country and timezone",
      "institutional_structure" => "Institutional structure",
      "main_campus" => "Main campus",
      "solution_interests" => "Solutions to explore",
      "review" => "Review and confirm",
      "welcome" => "Welcome"
    }.freeze

    class StepError < ArgumentError; end

    def initialize(user:)
      @user = user
    end

    def draft
      @draft ||= begin
        record = OnboardingDraft.find_or_create_by!(user: @user) do |created|
          created.current_step = STEPS.first
          created.payload = { "_progress" => { "completed" => [] } }
        end
        ensure_progress!(record)
        record
      end
    end

    def completed_steps
      Array(draft.payload.dig("_progress", "completed")).map(&:to_s) & STEPS
    end

    def resume_step
      return "welcome" if draft.completed?

      ensure_progress!(draft)
      draft.current_step.presence_in(STEPS) || first_incomplete_step
    end

    def first_incomplete_step
      STEPS.find { |step| step != "welcome" && !completed_steps.include?(step) } || "review"
    end

    def step_accessible?(step)
      step = step.to_s
      return false unless STEPS.include?(step)
      return true if draft.completed? && step == "welcome"
      return false if draft.completed?
      return true if step == resume_step
      return true if completed_steps.include?(step)

      false
    end

    def previous_step(step)
      index = STEPS.index(step.to_s)
      return nil if index.nil? || index.zero?

      STEPS[index - 1]
    end

    # Persist step data and mark complete, then advance current_step.
    def continue_step!(step, attrs)
      mutate_step!(step, attrs, complete: true, advance: true)
    end

    # Persist step data without marking complete or advancing (Save & exit).
    def save_step!(step, attrs)
      mutate_step!(step, attrs, complete: false, advance: false)
    end

    def complete!
      raise StepError, "already completed" if draft.completed?
      raise StepError, "incomplete" unless ready_to_provision?
      raise StepError, "confirmation required" unless ActiveModel::Type::Boolean.new.cast(draft.payload.dig("review", "confirmed"))

      Provisioner.new(user: @user, draft: draft).call!
    end

    def ready_to_provision?
      MANDATORY_STEPS.all? { |step| completed_steps.include?(step) && draft.payload[step].present? } &&
        ActiveModel::Type::Boolean.new.cast(draft.payload.dig("review", "confirmed"))
    end

    def country_label(code)
      COUNTRY_OPTIONS.find { |c| c[:value] == code.to_s.upcase }&.dig(:label) || code.to_s
    end

    def timezone_label(identifier)
      COUNTRY_OPTIONS.flat_map { |c| c[:timezones] }.find { |tz| tz[:value] == identifier.to_s }&.dig(:label) || identifier.to_s
    end

    def interest_label(key)
      INTEREST_CATALOGUE.find { |item| item[:key] == key.to_s }&.dig(:title) || key.to_s.humanize
    end

    def structure_label(value)
      STRUCTURE_OPTIONS.find { |item| item[:value] == value.to_s }&.dig(:title) || value.to_s.humanize
    end

    def timezone_options_for(country_code)
      country = COUNTRY_OPTIONS.find { |c| c[:value] == country_code.to_s.upcase }
      Array(country&.dig(:timezones))
    end

    def default_timezone_for(country_code)
      timezone_options_for(country_code).first&.dig(:value) || "UTC"
    end

    private

    def mutate_step!(step, attrs, complete:, advance:)
      step = step.to_s
      raise StepError, "unknown step" unless STEPS.include?(step)
      raise StepError, "already completed" if draft.completed?
      raise StepError, "step not accessible" unless step_accessible?(step) || step == resume_step

      sanitized = sanitize_step(step, attrs)
      validate_step!(step, sanitized) if complete

      payload = draft.payload.deep_dup
      payload[step] = sanitized
      progress = (payload["_progress"] || {}).deep_dup
      completed = Array(progress["completed"]).map(&:to_s)

      if complete
        completed |= [ step ]
        # Editing an earlier mandatory step after later work: keep later completions
        # unless review confirmation must be re-checked when mandatory data changes.
        if MANDATORY_STEPS.include?(step) && step != "review"
          completed.delete("review")
          payload.delete("review")
        end
      end

      progress["completed"] = (completed & STEPS)
      payload["_progress"] = progress

      next_step = if advance && complete
        first_incomplete_after(payload, step)
      else
        step
      end

      draft.update!(current_step: next_step, payload: payload)
      draft
    end

    def first_incomplete_after(payload, _step)
      completed = completed_steps_from(payload)
      STEPS.find { |s| s != "welcome" && !completed.include?(s) } || "welcome"
    end

    def completed_steps_from(payload)
      Array(payload.dig("_progress", "completed")).map(&:to_s) & STEPS
    end

    def next_step_after(step)
      index = STEPS.index(step.to_s)
      STEPS[[ index + 1, STEPS.length - 1 ].min]
    end

    def validate_step!(step, data)
      case step
      when "school_details"
        raise StepError, "School name is required" if data["school_name"].blank?
      when "country_configuration"
        raise StepError, "Country is required" if data["country_code"].blank?
        raise StepError, "Timezone is required" if data["timezone"].blank?
        raise StepError, "Timezone is not valid for the selected country" unless valid_timezone?(data["country_code"], data["timezone"])
      when "institutional_structure"
        raise StepError, "Choose how your institution is structured" if data["structure"].blank?
      when "main_campus"
        raise StepError, "Main campus name is required" if data["campus_name"].blank?
      when "review"
        raise StepError, "Please confirm your details to continue" unless ActiveModel::Type::Boolean.new.cast(data["confirmed"])
        (MANDATORY_STEPS - [ "review" ]).each do |required|
          raise StepError, "Complete #{STEP_TITLES[required]} before confirming" if draft.payload[required].blank?
        end
      end
    end

    def valid_timezone?(country_code, timezone)
      allowed = timezone_options_for(country_code).map { |tz| tz[:value] }
      return allowed.include?(timezone.to_s) if allowed.any?

      timezone.to_s.match?(%r{\A[A-Za-z]+(?:[_-][A-Za-z0-9]+)+(?:/[A-Za-z0-9_\-+]+)*\z})
    end

    def sanitize_step(step, attrs)
      data = attrs.to_h.deep_stringify_keys
      case step.to_s
      when "school_details"
        data.slice("school_name", "organisation_name", "legal_name").transform_values { |v| v.to_s.strip.presence }
      when "country_configuration"
        code = data["country_code"].to_s.upcase.presence
        timezone = data["timezone"].to_s.strip.presence
        timezone = default_timezone_for(code) if timezone.blank? && code.present?
        {
          "country_code" => code,
          "timezone" => timezone,
          "education_note" => data["education_note"].to_s.strip.presence
        }.compact
      when "institutional_structure"
        structure = data["structure"].presence_in(%w[independent multi_school])
        { "structure" => structure }.compact
      when "main_campus"
        {
          "campus_name" => data["campus_name"].to_s.strip.presence,
          "location_label" => data["location_label"].to_s.strip.presence
        }.compact
      when "solution_interests"
        interests = Array(data["interests"]).map(&:to_s) & INTEREST_KEYS
        { "interests" => interests }
      when "review"
        { "confirmed" => ActiveModel::Type::Boolean.new.cast(data["confirmed"]) }
      else
        {}
      end
    end

    def ensure_progress!(record)
      return if record.completed?

      payload = record.payload.is_a?(Hash) ? record.payload.deep_dup : {}
      progress = payload["_progress"]
      return if progress.is_a?(Hash) && progress.key?("completed")

      completed = []
      current_index = STEPS.index(record.current_step.to_s) || 0

      STEPS.each_with_index do |step, index|
        break if index >= current_index
        next if step == "welcome"

        data = payload[step]
        next if data.blank?
        # Legacy drafts: default-only country without later structure must not count as completed.
        if step == "country_configuration" && default_only_country?(data) && payload["institutional_structure"].blank?
          next
        end

        completed << step
      end

      first_incomplete = STEPS.find { |step| step != "welcome" && !completed.include?(step) } || record.current_step
      payload["_progress"] = { "completed" => completed }
      record.update!(payload: payload, current_step: first_incomplete)
    end

    def default_only_country?(data)
      data.is_a?(Hash) &&
        data["country_code"].to_s.upcase == "GH" &&
        data["timezone"].to_s == "Africa/Accra" &&
        data["education_note"].to_s.strip.blank?
    end
  end
end
