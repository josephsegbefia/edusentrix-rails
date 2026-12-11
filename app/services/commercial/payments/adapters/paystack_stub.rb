# frozen_string_literal: true

module Commercial
  module Payments
    module Adapters
      # Contract placeholder for Paystack. Live activation requires owner approval
      # and COMMERCIAL_LIVE_PAYMENTS. No network calls in this checkpoint.
      class PaystackStub
        Result = Data.define(:ok, :provider_reference, :amount_minor, :currency, :payload, :error)

        def self.verify(payment:, provider_reference:, amount_minor:, currency:)
          return Result.new(false, provider_reference, amount_minor, currency, {}, "live_paystack_disabled") if payment.live?

          # Non-live path may use recorded verification semantics for contract tests only.
          Recorded.verify(
            payment: payment,
            provider_reference: provider_reference,
            amount_minor: amount_minor,
            currency: currency
          )
        end
      end
    end
  end
end
