# frozen_string_literal: true

module Commercial
  module Payments
    # Recovers subscriptions left in pending_reconciliation after a verified payment
    # was recorded but entitlement activation failed. Never invents payment success.
    class Reconcile
      Error = Class.new(StandardError)
      Unavailable = Class.new(Error)

      def call(payment:)
        raise Unavailable, "payment not verified" unless payment.verified?

        invoice = payment.invoice.lock!
        subscription = invoice.subscription&.lock!
        raise Unavailable, "subscription missing" if subscription.blank?
        raise Unavailable, "not pending reconciliation" unless subscription.status == "pending_reconciliation" || invoice.status == "pending_reconciliation"

        Subscriptions::Activate.new.call(subscription: subscription, payment: payment)
        invoice.update!(status: "paid", amount_paid_minor: invoice.total_minor) unless invoice.paid?
        payment
      end
    end
  end
end
