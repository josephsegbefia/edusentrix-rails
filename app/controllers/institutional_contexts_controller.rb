# frozen_string_literal: true

class InstitutionalContextsController < ApplicationController
  layout "workspace"

  before_action :require_authentication!

  def show
    @memberships = current_user.memberships.active.includes(:organisation, :school, :campus, :role_assignments).order(:created_at)
    redirect_to after_authentication_path and return if @memberships.empty?
    redirect_to workspace_path and return if @memberships.one? && switch_single!(@memberships.first)
  end

  def update
    membership = current_user.memberships.active.find_by(id: params.require(:membership_id))
    unless membership
      redirect_to institutional_context_path, alert: "That school context is not available." and return
    end

    begin
      Auth::SessionManager.switch_membership!(session: current_auth_session, membership: membership)
      redirect_to workspace_path, notice: "Switched context."
    rescue ArgumentError => e
      redirect_to institutional_context_path, alert: e.message
    end
  end

  private

  def switch_single!(membership)
    Auth::SessionManager.switch_membership!(session: current_auth_session, membership: membership)
    true
  rescue ArgumentError
    false
  end
end
