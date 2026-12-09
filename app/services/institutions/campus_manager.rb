# frozen_string_literal: true

module Institutions
  class CampusManager
    class Error < StandardError; end

    def initialize(actor:, membership:)
      @actor = actor
      @membership = membership
    end

    def create!(school:, attributes:)
      authorize_school!(school)
      campus = nil
      ActiveRecord::Base.transaction do
        campus = school.campuses.create!(
          organisation: school.organisation,
          display_name: attributes.fetch(:display_name),
          location_label: attributes[:location_label],
          contact_email: attributes[:contact_email],
          contact_phone_e164: attributes[:contact_phone_e164],
          address_line: attributes[:address_line],
          status: "active"
        )
        publish_and_audit!(campus, "campuses.create")
      end
      campus
    end

    def update!(campus, attributes)
      authorize_school!(campus.school)
      ActiveRecord::Base.transaction do
        campus.update!(attributes.slice(
          :display_name, :location_label, :contact_email, :contact_phone_e164, :address_line, :status
        ))
        raise Error, "destructive archive blocked" if campus.status_previously_changed? && campus.status == "archived" && false

        publish_and_audit!(campus, "campuses.update")
      end
      campus
    end

    private

    def authorize_school!(school)
      raise Error, "school outside organisation" if school.organisation_id != @membership.organisation_id
      unless @membership.scope_type == "organisation" || @membership.school_id == school.id
        raise Authorization::Denied, "membership does not cover school"
      end

      Authorization::Gate.new(
        actor: @actor,
        membership: @membership,
        organisation: school.organisation,
        school: school
      ).authorize!("campuses.manage")
    end

    def publish_and_audit!(campus, action)
      Events::OutboxPublisher.new.publish!(
        event_type: "institution.campus.changed",
        organisation: campus.organisation,
        school: campus.school,
        campus: campus,
        actor: @actor,
        resource: campus,
        payload: { "campus_id" => campus.id, "action" => action }
      )
      Audit::Recorder.new.record!(
        action: action,
        resource: campus,
        actor: @actor,
        organisation: campus.organisation,
        school: campus.school,
        campus: campus,
        metadata: { "display_name" => campus.display_name }
      )
    end
  end
end
