# frozen_string_literal: true

module Cable
  # Short-lived signed identity for Dev Lab realtime demos only.
  # Not a production authentication mechanism.
  module DevToken
    PURPOSE = "cable-dev-identity"
    TTL = 15.minutes

    module_function

    def issue(user:, membership: nil)
      raise SecurityError, "Dev Cable tokens require development" unless Rails.env.development?
      raise SecurityError, "Dev Lab must be enabled" unless DevLab.enabled?

      verifier.generate(
        {
          user_id: user.id,
          membership_id: membership&.id,
          issued_at: Time.current.to_i
        },
        purpose: PURPOSE,
        expires_in: TTL
      )
    end

    def verify(token)
      return nil unless Rails.env.development?
      return nil unless DevLab.enabled?

      data = verifier.verify(token, purpose: PURPOSE)
      data.deep_symbolize_keys
    rescue ActiveSupport::MessageVerifier::InvalidSignature
      nil
    end

    def verifier
      Rails.application.message_verifier("edusentrix/cable-dev")
    end
  end
end
