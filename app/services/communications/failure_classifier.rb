# frozen_string_literal: true

module Communications
  module FailureClassifier
    TEMPORARY = "temporary_infrastructure"
    RATE_LIMIT = "provider_rate_limit"
    INVALID_DESTINATION = "permanent_invalid_destination"
    INVALID_CREDENTIALS = "invalid_credentials"
    POLICY_REJECTION = "policy_rejection"
    ALLOWANCE = "insufficient_allowance"
    UNKNOWN_OUTCOME = "unknown_provider_outcome"
    EXPIRED = "expired_communication"

    RETRYABLE = [ TEMPORARY, RATE_LIMIT, UNKNOWN_OUTCOME ].freeze

    module_function

    def classify(error)
      message = error.to_s.downcase
      return INVALID_CREDENTIALS if message.include?("missing arkesel") || message.include?("credential")
      return RATE_LIMIT if message.include?("rate") || message.include?("hourly dispatch limit")
      return INVALID_DESTINATION if message.include?("allowlist") || message.include?("invalid destination") || message.include?("undeliverable")
      return POLICY_REJECTION if message.include?("policy") || message.include?("suppressed") || message.include?("opt")
      return EXPIRED if message.include?("expired")
      return ALLOWANCE if message.include?("allowance") || message.include?("quota")
      return UNKNOWN_OUTCOME if message.include?("timeout") || message.include?("ambiguous")
      return TEMPORARY if message.include?("transport") || message.include?("http=5") || message.include?("connection")

      TEMPORARY
    end

    def retryable?(failure_class)
      RETRYABLE.include?(failure_class.to_s)
    end

    def terminal_status(failure_class)
      case failure_class.to_s
      when INVALID_DESTINATION then "undeliverable"
      when EXPIRED, POLICY_REJECTION then "suppressed"
      when UNKNOWN_OUTCOME then "unknown"
      else "failed"
      end
    end
  end
end
