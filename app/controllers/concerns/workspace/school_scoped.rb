# frozen_string_literal: true

module Workspace
  module SchoolScoped
    extend ActiveSupport::Concern

    private

    def require_current_school!
      return if current_school.present?

      redirect_to workspace_path, alert: "Choose a school context to manage these records."
      false
    end

    def school_scope
      current_school
    end

    def resource_scope
      @resource_scope ||= Authorization::ResourceScope.new(
        membership: current_membership,
        organisation: current_organisation,
        school: current_school,
        campus: current_membership.scope_type == "campus" ? current_membership.campus : nil
      )
    end

    def scoped_relation(relation)
      resource_scope.relation(relation)
    end

    def authorize_scoped_record!(record)
      return if resource_scope.allows_record?(record)

      raise Authorization::Denied, "record outside institutional resource scope"
    end


    def audit!(action, resource, metadata: {})
      Audit::Recorder.new.record!(
        actor: current_user,
        organisation: current_organisation,
        school: current_school,
        campus: current_campus,
        action: action,
        resource: resource,
        outcome: "success",
        metadata: metadata
      )
      publish_directory_invalidation!(action, resource)
    end

    def publish_directory_invalidation!(action, resource)
      event_type =
        case action.to_s
        when /\A(students|guardians|staff_members|guardian_relationships)\./
          "institution.people.changed"
        when /\A(academic_years|academic_periods|class_sections|subjects|teaching_assignments|education_levels)\./
          "institution.academic.structure.changed"
        end
      return if event_type.blank?

      Events::OutboxPublisher.new.publish!(
        event_type: event_type,
        organisation: current_organisation,
        school: current_school,
        campus: current_campus,
        actor: current_user,
        resource: resource,
        payload: {
          "action" => action.to_s,
          "resource_type" => resource.class.name,
          "resource_id" => resource.id
        }
      )
    end
  end
end
