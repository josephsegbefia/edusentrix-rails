# frozen_string_literal: true

module Onboarding
  # Transactional, idempotent institutional provisioning for school owners.
  class Provisioner
    class ProvisionError < StandardError; end

    def initialize(user:, draft:)
      @user = user
      @draft = draft
    end

    def call!
      raise ProvisionError, "user inactive" unless @user.active? && @user.phone_verified?

      existing = existing_owner_membership

      if @draft.completed?
        raise ProvisionError, "draft completed without membership" unless existing
        return existing
      end

      raise ProvisionError, "draft incomplete" unless Wizard.new(user: @user).ready_to_provision?

      result = nil
      ActiveRecord::Base.transaction do
        existing = Membership.joins(:role_assignments)
          .where(user_id: @user.id, status: "active", role_assignments: { role_key: %w[school_owner organisation_owner] })
          .includes(:organisation, :school)
          .lock
          .first
        if existing
          @draft.update!(current_step: "welcome", completed_at: Time.current)
          result = existing
        else
          result = provision_fresh!
        end
      end
      result
    end

    private

    def provision_fresh!
      school_details = @draft.payload.fetch("school_details")
      country = @draft.payload.fetch("country_configuration")
      structure = @draft.payload.fetch("institutional_structure")
      campus_details = @draft.payload.fetch("main_campus")
      interests = @draft.payload.dig("solution_interests", "interests") || []

      country_code = country.fetch("country_code").to_s.upcase
      ensure_country!(country_code)

      org_name = school_details["organisation_name"].presence || school_details.fetch("school_name")
      governance_mode = case structure["structure"].to_s
      when "multi_school" then "educational_organisation"
      else "independent_school"
      end
      organisation = Organisation.create!(
        display_name: org_name,
        legal_name: school_details["legal_name"].presence,
        country_code: country_code,
        default_timezone: country["timezone"].presence || default_timezone_for(country_code),
        status: "active",
        governance_mode: governance_mode
      )

      school = School.create!(
        organisation: organisation,
        display_name: school_details.fetch("school_name"),
        school_classification: "mixed",
        country_code: country_code,
        timezone: country["timezone"].presence || organisation.default_timezone,
        status: "active",
        solution_interests: interests
      )

      campus = Campus.create!(
        school: school,
        organisation: organisation,
        display_name: campus_details["campus_name"].presence || "Main campus",
        location_label: campus_details["location_label"],
        status: "active"
      )

      membership = if governance_mode == "educational_organisation"
        unless Authorization::RoleCatalogue.keys.include?("organisation_owner")
          raise ProvisionError, "organisation_owner role is not configured"
        end

        Membership.create!(
          user: @user,
          organisation: organisation,
          school: nil,
          scope_type: "organisation",
          status: "active",
          activated_at: Time.current
        ).tap do |row|
          RoleAssignment.create!(membership: row, role_key: "organisation_owner")
        end
      else
        Membership.create!(
          user: @user,
          organisation: organisation,
          school: school,
          scope_type: "school",
          status: "active",
          activated_at: Time.current
        ).tap do |row|
          RoleAssignment.create!(membership: row, role_key: "school_owner")
        end
      end

      # Record interests only — never create commercial entitlements/subscriptions.
      @draft.payload = @draft.payload.merge(
        "provisioned" => {
          "organisation_id" => organisation.id,
          "school_id" => school.id,
          "campus_id" => campus.id,
          "membership_id" => membership.id,
          "structure" => structure["structure"],
          "interests" => interests
        }
      )
      @draft.current_step = "welcome"
      @draft.completed_at = Time.current
      @draft.save!

      Events::OutboxPublisher.new.publish!(
        event_type: "platform.audit.recorded",
        organisation: organisation,
        school: school,
        campus: campus,
        actor: @user,
        resource: school,
        payload: { "action" => "onboarding.provisioned" }
      )

      Audit::Recorder.new.record!(
        action: "onboarding.school_provisioned",
        resource: school,
        actor: @user,
        organisation: organisation,
        school: school,
        campus: campus,
        metadata: {
          "structure" => structure["structure"],
          "interests" => interests,
          "membership_id" => membership.id
        }
      )

      membership
    end

    def existing_owner_membership
      Membership.joins(:role_assignments)
        .where(user_id: @user.id, status: "active", role_assignments: { role_key: %w[school_owner organisation_owner] })
        .includes(:organisation, :school)
        .first
    end

    def ensure_country!(code)
      CountryConfiguration.find_or_create_by!(country_code: code) do |country|
        country.display_name = code
        country.default_currency = code == "GH" ? "GHS" : "USD"
        country.default_locale = "en"
        country.default_timezone = default_timezone_for(code)
        country.phone_country_code = code == "GH" ? "+233" : "+1"
        country.education_system_metadata = {}
        country.commercially_supported = false
        country.status = "active"
      end
    end

    def default_timezone_for(code)
      { "GH" => "Africa/Accra", "NG" => "Africa/Lagos", "KE" => "Africa/Nairobi" }.fetch(code, "UTC")
    end
  end
end
