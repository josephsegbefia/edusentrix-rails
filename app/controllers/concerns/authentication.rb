# frozen_string_literal: true

module Authentication
  extend ActiveSupport::Concern

  included do
    before_action :establish_current_from_session
    helper_method :current_user, :current_auth_session, :signed_in?
  end

  def current_user
    @current_user
  end

  def current_auth_session
    @current_auth_session
  end

  def signed_in?
    current_user.present?
  end

  def require_authentication!
    return if current_user.present?

    respond_to do |format|
      format.html { redirect_to sign_in_path, alert: "Please sign in to continue." }
      format.json { render json: { error: "unauthorized" }, status: :unauthorized }
      format.any { head :unauthorized }
    end
  end

  def require_no_authentication!
    return unless current_user.present?

    redirect_to after_authentication_path
  end

  def issue_session_cookie!(session_issue)
    Auth::SessionManager.set_session_cookie(cookies, session_issue.raw_token, request: request)
    @current_auth_session = session_issue.session
    @current_user = session_issue.session.user
    Auth::SessionManager.establish_current!(session_issue.session)
  end

  def clear_session_cookie!
    if current_auth_session
      Auth::SessionManager.revoke!(current_auth_session)
    end
    Auth::SessionManager.clear_session_cookie(cookies)
    @current_auth_session = nil
    @current_user = nil
    Current.clear_institutional_context!
  end

  def after_authentication_path
    return onboarding_path if current_user && needs_onboarding?
    return institutional_context_path if current_user && needs_context_selection?
    if current_user
      membership = Auth::SessionManager.operable_membership(current_auth_session&.membership)
      if membership && Workspace::Persona.new(membership: membership).presentation == :guardian
        return family_root_path
      end

      return workspace_path
    end

    root_path
  end

  def needs_onboarding?
    return false if current_user.blank?
    return false if current_user.memberships.active.exists?

    draft = current_user.onboarding_draft
    draft.nil? || !draft.completed?
  end

  def needs_context_selection?
    return false if current_user.blank?
    return false if current_auth_session&.membership.present? && Auth::SessionManager.operable_membership(current_auth_session.membership)

    eligible_memberships_for(current_user).size > 1
  end

  def eligible_memberships_for(user)
    user.memberships.active.includes(:organisation, :school, :campus, :role_assignments).select do |membership|
      Auth::SessionManager.operable_membership(membership).present?
    end
  end

  def establish_current_from_session
    Current.clear_institutional_context! if defined?(Current)

    session_record = Auth::SessionManager.find_from_request(request)
    return unless session_record

    user = session_record.user
    unless user.status == "active"
      Auth::SessionManager.revoke!(session_record)
      Auth::SessionManager.clear_session_cookie(cookies)
      return
    end

    @current_auth_session = session_record
    @current_user = user
    Auth::SessionManager.establish_current!(session_record)
  end

  def store_pending_auth!(attrs)
    session[:pending_auth] = attrs.deep_stringify_keys
  end

  def pending_auth
    session[:pending_auth]
  end

  def clear_pending_auth!
    session.delete(:pending_auth)
  end
end
