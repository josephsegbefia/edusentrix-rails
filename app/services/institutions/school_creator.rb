# frozen_string_literal: true

module Institutions
  class SchoolCreator
    class Error < StandardError; end

    def initialize(actor:, membership:)
      @actor = actor
      @membership = membership
    end

    def create!(attributes)
      organisation = @membership.organisation
      gate = Authorization::Gate.new(
        actor: @actor,
        membership: @membership,
        organisation: organisation,
        school: @membership.school,
        campus: @membership.campus
      )
      gate.authorize!("schools.create")
      raise Error, "organisation-scoped membership required" unless @membership.scope_type == "organisation"

      school = nil
      ActiveRecord::Base.transaction do
        school = organisation.schools.create!(
          display_name: attributes.fetch(:display_name),
          school_classification: attributes[:school_classification].presence || "mixed",
          country_code: attributes[:country_code].presence || organisation.country_code,
          timezone: attributes[:timezone].presence || organisation.default_timezone,
          contact_email: attributes[:contact_email],
          contact_phone_e164: attributes[:contact_phone_e164],
          contact_address: attributes[:contact_address],
          status: "active"
        )

        Events::OutboxPublisher.new.publish!(
          event_type: "institution.school.created",
          organisation: organisation,
          school: school,
          actor: @actor,
          resource: school,
          payload: { "school_id" => school.id }
        )

        Audit::Recorder.new.record!(
          action: "schools.create",
          resource: school,
          actor: @actor,
          organisation: organisation,
          school: school,
          metadata: { "display_name" => school.display_name }
        )
      end
      school
    end
  end
end
