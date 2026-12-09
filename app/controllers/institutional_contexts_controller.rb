# frozen_string_literal: true

class InstitutionalContextsController < ApplicationController
  layout "workspace"

  before_action :require_authentication!

  def show
    @memberships = eligible_memberships_for(current_user).sort_by { |m| m.school&.display_name || m.organisation.display_name }
    redirect_to after_authentication_path and return if @memberships.empty?

    if @memberships.one?
      if switch_single!(@memberships.first)
        redirect_to workspace_path and return
      end
    end
  end

  def update
    membership = current_user.memberships.active.find_by(id: params.require(:membership_id))
    operable = Auth::SessionManager.operable_membership(membership)

    unless operable
      redirect_to institutional_context_path, alert: "That school context is not available." and return
    end

    begin
      Auth::SessionManager.switch_membership!(session: current_auth_session, membership: operable)
      redirect_to workspace_path, notice: "Switched school context."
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
