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

    INTEREST_KEYS = %w[timetable finance academics connect admissions attendance].freeze

    def initialize(user:)
      @user = user
    end

    def draft
      @draft ||= OnboardingDraft.find_or_create_by!(user: @user) do |record|
        record.current_step = STEPS.first
        record.payload = {}
      end
    end

    def update_step!(step, attrs)
      raise ArgumentError, "unknown step" unless STEPS.include?(step.to_s)
      raise ArgumentError, "already completed" if draft.completed?

      payload = draft.payload.deep_dup
      payload[step.to_s] = sanitize_step(step, attrs)
      next_step = next_step_after(step)

      draft.update!(
        current_step: next_step,
        payload: payload
      )
      draft
    end

    def complete!
      raise ArgumentError, "already completed" if draft.completed?
      raise ArgumentError, "incomplete" unless ready_to_provision?

      Provisioner.new(user: @user, draft: draft).call!
    end

    def ready_to_provision?
      required = %w[school_details country_configuration institutional_structure main_campus]
      required.all? { |step| draft.payload[step].present? }
    end

    private

    def next_step_after(step)
      index = STEPS.index(step.to_s)
      STEPS[[ index + 1, STEPS.length - 1 ].min]
    end

    def sanitize_step(step, attrs)
      data = attrs.to_h.deep_stringify_keys
      case step.to_s
      when "school_details"
        data.slice("school_name", "organisation_name", "legal_name")
      when "country_configuration"
        data.slice("country_code", "timezone", "education_note")
      when "institutional_structure"
        structure = data["structure"].presence_in(%w[independent multi_school]) || "independent"
        { "structure" => structure }
      when "main_campus"
        data.slice("campus_name", "location_label")
      when "solution_interests"
        interests = Array(data["interests"]).map(&:to_s) & INTEREST_KEYS
        { "interests" => interests }
      when "review"
        { "confirmed" => ActiveModel::Type::Boolean.new.cast(data["confirmed"]) }
      else
        {}
      end
    end
  end
end
