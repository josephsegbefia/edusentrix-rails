# frozen_string_literal: true

module Auth
  # Sensitive operations require a fresh step_up OTP. Full recovery/provider choices remain O-02.
  # SMS possession alone is never enough for verified-contact changes or financial authority.
  class StepUp
    SENSITIVE_ACTIONS = %w[
      contact.phone.change
      contact.email.change
      role.privileged.assign
      billing.authority.change
      finance.authority.change
      invitation.accept.privileged
    ].freeze

    WINDOW = 10.minutes

    class Required < StandardError; end
    class Disabled < StandardError; end

    def self.required_for?(action)
      SENSITIVE_ACTIONS.include?(action.to_s)
    end

    # Contact recovery / change remains disabled until O-02 recovery decisions land.
    def self.contact_change_enabled?
      false
    end

    def self.ensure!(action:, user:, challenge_id: nil, code: nil)
      raise Disabled, "Contact recovery and change flows are disabled pending O-02 owner decisions." if action.to_s.start_with?("contact.") && !contact_change_enabled?
      return true unless required_for?(action)

      raise Required, "step-up required" if challenge_id.blank? || code.blank?

      result = OtpVerifier.new.verify!(challenge_id: challenge_id, code: code, purpose: "step_up")
      raise Required, "step-up failed: #{result.error}" unless result.success?
      raise Required, "step-up identity mismatch" if result.challenge.user_id.present? && result.challenge.user_id != user.id

      true
    end
  end
end
