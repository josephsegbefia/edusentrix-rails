# frozen_string_literal: true

module Workspace
  class InvitationsController < ApplicationController
    include PhoneParams

    layout "workspace"

    before_action :require_authentication!
    before_action :require_workspace_context!

    def new
      @roles = Invitations::Issuer::INVITABLE_ROLES
    end

    def create
      begin
        phone = resolved_phone_param
        raise Auth::PhoneNormalizer::InvalidPhoneError, "blank" if phone.blank?

        issue = Invitations::Issuer.new(actor: current_user, membership: @membership).issue!(
          destination: Auth::PhoneNormalizer.normalize!(phone, country_code: resolved_country_code_param).e164,
          role_key: params.require(:role_key),
          scope_type: @membership.scope_type,
          organisation: @membership.organisation,
          school: @membership.school,
          campus: @membership.campus,
          request: request
        )
        notice = "Invitation issued."
        notice += " Dev Lab token available in deliveries." if DevLab.enabled?
        redirect_to workspace_path, notice: notice
      rescue Invitations::Issuer::IssueError, Authorization::Denied, Auth::PhoneNormalizer::InvalidPhoneError => e
        flash.now[:alert] = e.message
        @roles = Invitations::Issuer::INVITABLE_ROLES
        render :new, status: :unprocessable_entity
      end
    end

    private

    def require_workspace_context!
      @membership = Auth::SessionManager.operable_membership(current_auth_session&.membership)
      unless @membership
        redirect_to institutional_context_path, alert: "Choose a school context first." and return
      end

      Authorization::Gate.new(
        actor: current_user,
        membership: @membership,
        organisation: @membership.organisation,
        school: @membership.school,
        campus: @membership.campus
      ).authorize!("invitations.sms.manage")
    rescue Authorization::Denied
      redirect_to workspace_path, alert: "You are not authorized to invite staff."
    end
  end
end
