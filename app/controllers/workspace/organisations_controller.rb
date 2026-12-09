# frozen_string_literal: true

module Workspace
  class OrganisationsController < BaseController
    def show
      return unless authorize_workspace!("school.settings.manage")

      unless institutional_experience.show_organisation_nav?
        redirect_to (current_school.present? ? workspace_school_path(current_school) : workspace_path),
                    alert: "Organisation management is not part of this school workspace." and return
      end

      set_page!(
        title: "Organisation",
        breadcrumbs: [
          { label: "Home", path: workspace_path },
          { label: "Organisation", path: workspace_organisation_path }
        ]
      )
      @organisation = current_organisation
      @can_edit = current_membership.scope_type == "organisation" && workspace_gate.allow?("school.settings.manage")
      load_organisation_profile!
    end

    def update
      return unless authorize_workspace!("school.settings.manage")
      raise Authorization::Denied, "organisation-scoped membership required" unless current_membership.scope_type == "organisation"

      current_organisation.update!(organisation_params)
      Audit::Recorder.new.record!(
        action: "organisations.update",
        resource: current_organisation,
        actor: current_user,
        organisation: current_organisation,
        metadata: { "changed" => current_organisation.previous_changes.keys }
      )
      redirect_to workspace_organisation_path, notice: "Organisation updated."
    rescue ActiveRecord::RecordInvalid => error
      flash.now[:alert] = error.record.errors.full_messages.to_sentence
      @organisation = current_organisation
      @can_edit = true
      load_organisation_profile!
      render :show, status: :unprocessable_entity
    rescue Authorization::Denied
      redirect_to workspace_path, alert: "Organisation-wide changes require organisation authority."
    end

    private

    def load_organisation_profile!
      schools = if current_membership.scope_type == "organisation"
        current_organisation.schools
      else
        current_organisation.schools.where(id: current_school&.id)
      end
      campuses = Campus.where(school_id: schools.select(:id))
      memberships = if current_membership.scope_type == "organisation"
        current_organisation.memberships
      else
        current_organisation.memberships.where(school_id: current_school&.id)
      end

      @profile_stats = [
        { key: "schools", label: "Schools", value: schools.count, hint: "Visible in your context", icon: "building-2", accent: "violet" },
        { key: "campuses", label: "Campuses", value: campuses.count, hint: "Sites under those schools", icon: "map-pin", accent: "blue" },
        { key: "active_schools", label: "Active schools", value: schools.active.count, hint: "Currently operational", icon: "check-square", accent: "teal" },
        { key: "memberships", label: "Memberships", value: memberships.active.count, hint: "Active login access rows", icon: "users", accent: "amber" }
      ]
      @recent_schools = schools.order(updated_at: :desc).limit(5)
    end

    def organisation_params
      params.require(:organisation).permit(:display_name, :legal_name, :contact_email, :contact_phone_e164, :default_timezone)
    end
  end
end
