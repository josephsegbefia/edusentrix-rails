# frozen_string_literal: true

module Workspace
  class MembershipsController < BaseController
    def suspend
      return unless authorize_workspace!("people.memberships.manage")

      target = scoped_memberships.find(params[:id])
      Team::MembershipManager.new(actor: current_user, membership: current_membership).suspend!(target)
      redirect_to member_workspace_team_path(target), notice: "Membership suspended."
    rescue Team::MembershipManager::Error, Authorization::Denied, ActiveRecord::RecordNotFound => error
      redirect_to workspace_team_path, alert: error.message
    end

    def restore
      return unless authorize_workspace!("people.memberships.manage")

      target = scoped_memberships.find(params[:id])
      Team::MembershipManager.new(actor: current_user, membership: current_membership).restore!(target)
      redirect_to member_workspace_team_path(target), notice: "Membership restored."
    rescue Team::MembershipManager::Error, Authorization::Denied, ActiveRecord::RecordNotFound => error
      redirect_to workspace_team_path, alert: error.message
    end

    private

    def scoped_memberships
      if current_membership.scope_type == "organisation"
        Membership.where(organisation_id: current_organisation.id)
      else
        Membership.where(organisation_id: current_organisation.id, school_id: [ nil, current_school&.id ])
      end
    end
  end
end
