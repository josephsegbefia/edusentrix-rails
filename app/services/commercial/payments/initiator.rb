# frozen_string_literal: true

module Commercial
  module Payments
    class Initiator
      Error = Class.new(StandardError)

      def call(invoice:, provider:, environment:)
        raise Error, "live payments disabled" if environment == "live" && !Environment.live_payments_enabled?
        raise Error, "unknown provider" unless adapter_for(provider)

        Payment.create!(
          invoice: invoice,
          organisation_id: invoice.organisation_id,
          provider: provider,
          status: "initiated",
          currency: invoice.currency,
          amount_minor: invoice.total_minor,
          environment: environment,
          idempotency_key: "pay-#{invoice.id}-#{provider}",
          provider_payload: { initiated_at: Time.current.iso8601 }
        )
      rescue ActiveRecord::RecordNotUnique
        Payment.find_by!(idempotency_key: "pay-#{invoice.id}-#{provider}")
      end

      private

      def adapter_for(provider)
        case provider.to_s
        when "recorded" then Adapters::Recorded
        when "paystack" then Adapters::PaystackStub
        end
      end
    end
  end
end
