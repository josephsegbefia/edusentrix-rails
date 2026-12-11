# frozen_string_literal: true

module Commercial
  module Payments
    # Atomic commercial activation: verified payment → invoice paid → subscription → entitlements.
    # Failures after payment recording leave pending_reconciliation (payment is never lost).
    class Activation
      Error = Class.new(StandardError)

      def call(payment:)
        raise Error, "payment not verified" unless payment.verified?

        invoice = payment.invoice.lock!
        subscription = invoice.subscription&.lock!

        unless Environment.allow_activation_for?(payment)
          raise Error, payment.live? ? "refusing live activation" : "test payment cannot activate live entitlement"
        end

        invoice.update!(status: "paid", amount_paid_minor: invoice.total_minor) unless invoice.paid?

        if subscription.nil?
          invoice.update!(status: "pending_reconciliation")
          return payment
        end

        begin
          Subscriptions::Activate.new.call(subscription: subscription, payment: payment)
        rescue StandardError => error
          subscription.update!(status: "pending_reconciliation", metadata: subscription.metadata.merge("activation_error" => error.message))
          invoice.update!(status: "pending_reconciliation")
          raise
        end

        payment
      end
    end
  end
end
