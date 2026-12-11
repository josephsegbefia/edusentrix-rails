# frozen_string_literal: true

module Webhooks
  # Provider callbacks. Disabled unless EDUSENTRIX_COMMS_WEBHOOKS=true.
  # Never trusts unverified payloads to change delivery state.
  class CommunicationsController < ActionController::API
    def arkesel
      unless ENV["EDUSENTRIX_COMMS_WEBHOOKS"] == "true"
        return render json: { error: "webhooks_disabled" }, status: :service_unavailable
      end

      # Arkesel webhook signature verification must use provider-documented secrets.
      # Until owner-approved verification material exists, reject all live callbacks.
      render json: { error: "arkesel_webhook_verification_not_configured" }, status: :unauthorized
    end
  end
end
