# frozen_string_literal: true

module Institutions
  class SchoolUpdater
    class Error < StandardError; end

    def initialize(actor:, membership:)
      @actor = actor
      @membership = membership
    end

    def update!(school, attributes)
      raise Error, "school outside organisation" if school.organisation_id != @membership.organisation_id
      unless covers_school?(school)
        raise Authorization::Denied, "membership does not cover school"
      end

      gate = Authorization::Gate.new(
        actor: @actor,
        membership: @membership,
        organisation: @membership.organisation,
        school: school,
        campus: @membership.campus
      )
      gate.authorize!("school.settings.manage")

      ActiveRecord::Base.transaction do
        school.update!(attributes.slice(
          :display_name, :school_classification, :country_code, :timezone,
          :contact_email, :contact_phone_e164, :contact_address, :branding_preferences, :solution_interests
        ))

        Events::OutboxPublisher.new.publish!(
          event_type: "institution.school.updated",
          organisation: school.organisation,
          school: school,
          actor: @actor,
          resource: school,
          payload: { "school_id" => school.id }
        )

        Audit::Recorder.new.record!(
          action: "schools.update",
          resource: school,
          actor: @actor,
          organisation: school.organisation,
          school: school,
          metadata: { "changed" => school.previous_changes.keys }
        )
      end
      school
    end

    def attach_logo!(school, io:, filename:, content_type:)
      raise Error, "school outside organisation" if school.organisation_id != @membership.organisation_id
      unless covers_school?(school)
        raise Authorization::Denied, "membership does not cover school"
      end

      gate = Authorization::Gate.new(
        actor: @actor,
        membership: @membership,
        organisation: school.organisation,
        school: school
      )
      gate.authorize!("files.upload")
      gate.authorize!("school.settings.manage")

      raise Error, "logo must be an image" unless content_type.to_s.start_with?("image/")

      file = Storage::Uploader.new.upload!(
        io: io,
        filename: filename,
        content_type: content_type,
        organisation: school.organisation,
        school: school,
        purpose: "school_logo",
        uploaded_by: @actor
      )
      school.update!(logo_institutional_file_id: file.id)
      file
    end

    private

    def covers_school?(school)
      return true if @membership.scope_type == "organisation"

      @membership.school_id == school.id
    end
  end
end
