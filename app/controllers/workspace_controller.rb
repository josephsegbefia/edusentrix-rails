# frozen_string_literal: true

class WorkspaceController < ApplicationController
  layout "workspace"

  before_action :require_authentication!
  before_action :require_operable_membership!

  def show
    @membership = Auth::SessionManager.operable_membership(current_auth_session.membership)
    @organisation = @membership.organisation
    @school = @membership.school
    @campus = @membership.campus || @school&.campuses&.active&.order(:created_at)&.first
    @roles = @membership.role_assignments.map(&:role_key)
    @onboarding_completed = current_user.onboarding_draft&.completed? || false
    @available_memberships = current_user.memberships.active.includes(:organisation, :school, :campus, :role_assignments)
  end

  private

  def require_operable_membership!
    membership = Auth::SessionManager.operable_membership(current_auth_session&.membership)
    return if membership.present?

    if needs_onboarding?
      redirect_to onboarding_path and return
    end

    if current_user.memberships.active.exists?
      redirect_to institutional_context_path, alert: "Choose a school context to continue." and return
    end

    redirect_to onboarding_path, alert: "Finish school setup to open your workspace."
  end
end
