# frozen_string_literal: true

module Commercial
  module Payments
    module Adapters
      # Isolated test/dev adapter. Confirmations never imply live commercial activation
      # unless environment rules and Activation permit it.
      class Recorded
        Result = Data.define(:ok, :provider_reference, :amount_minor, :currency, :payload, :error)

        def self.verify(payment:, provider_reference:, amount_minor:, currency:)
          if amount_minor.to_i != payment.amount_minor || currency.to_s.upcase != payment.currency
            return Result.new(false, provider_reference, amount_minor, currency, {}, "amount_or_currency_mismatch")
          end

          Result.new(true, provider_reference.presence || "recorded-#{payment.id}", payment.amount_minor, payment.currency, { adapter: "recorded" }, nil)
        end
      end
    end
  end
end
