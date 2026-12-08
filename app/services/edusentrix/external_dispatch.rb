# frozen_string_literal: true

module Edusentrix
  # Gate for SMS/email/payment/provider calls.
  # Disabled by default until explicitly configured and authorized.
  module ExternalDispatch
    class DisabledError < StandardError; end

    module_function

    def enabled?
      Edusentrix::Runtime.external_dispatch_enabled?
    end

    def ensure_enabled!(channel)
      return true if enabled?

      raise DisabledError,
            "External #{channel} dispatch is disabled (set EDUSENTRIX_EXTERNAL_DISPATCH=true only when authorized)"
    end
  end
end
