# frozen_string_literal: true

module Workspace
  class TeamController < BaseController
    def show
      return unless authorize_workspace!("people.memberships.read")

      set_page!(title: "Team & permissions", breadcrumbs: [
        { label: "Home", path: workspace_path },
        { label: "Team & permissions" }
      ])
      @directory = People::TeamDirectory.new(
        scope: team_scope,
        organisation: current_organisation,
        school: current_school,
        params: params
      )
      @can_invite = workspace_gate.allow?("invitations.sms.manage")
      @can_manage = workspace_gate.allow?("people.memberships.manage")
      @roles = Invitations::Issuer::INVITABLE_ROLES.select { |role| Authorization::RoleCatalogue.allowed_for_scope?(role, current_membership.scope_type) }
    end

    def member
      return unless authorize_workspace!("people.memberships.read")

      @member = team_scope.includes(:user, :role_assignments, :permission_overrides).find(params[:id])
      set_page!(title: @member.user.display_name, breadcrumbs: [
        { label: "Home", path: workspace_path },
        { label: "Team", path: workspace_team_path },
        { label: @member.user.display_name }
      ])
      @gate_preview = Authorization::Gate.new(
        actor: @member.user,
        membership: @member,
        organisation: @member.organisation,
        school: @member.school,
        campus: @member.campus
      )
      @role_permissions = Authorization::RoleCatalogue.permissions_for(@member.role_assignments.map(&:role_key))
      @overrides = @member.permission_overrides
      @effective = @gate_preview.effective_permissions
      @can_manage = workspace_gate.allow?("people.memberships.manage")
    rescue ActiveRecord::RecordNotFound
      redirect_to workspace_team_path, alert: "Member not found in your context."
    end

    private

    def team_scope
      if current_membership.scope_type == "organisation"
        Membership.where(organisation_id: current_organisation.id)
      else
        Membership.where(organisation_id: current_organisation.id, school_id: [ nil, current_school&.id ])
      end
    end
  end
end
