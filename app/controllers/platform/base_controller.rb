# frozen_string_literal: true

module Platform
  # Appsentrix platform plane — explicitly separated from school membership.
  # No insecure default super-admin. High-risk publish remains fail-closed until step-up approved.
  class BaseController < ApplicationController
    layout "workspace"

    before_action :require_authentication!
    before_action :require_platform_operator!
    before_action :establish_platform_context!

    helper_method :platform_gate

    private

    def require_platform_operator!
      return if current_user&.platform_operator?

      render plain: "Platform operator required. School roles do not grant Appsentrix commercial administration.", status: :forbidden
    end

    def establish_platform_context!
      Current.establish!(actor: current_user, platform_context: true, request_id: request.request_id)
    end

    def platform_gate
      @platform_gate ||= Authorization::Gate.new(actor: current_user, platform_context: true)
    end

    def authorize_platform!(permission_key)
      platform_gate.authorize!(permission_key)
      true
    rescue Authorization::Denied, Authorization::UnknownPermission => error
      render plain: error.message, status: :forbidden
      false
    end

    def require_publish_authority!
      # Privileged commercial publication requires approved step-up (O-02 / OPEN).
      # Until provisioning and step-up are approved, publish stays unavailable.
      raise Auth::StepUp::Disabled, "Commercial publication requires approved privileged step-up and platform administrator provisioning."
    end
  end
end
