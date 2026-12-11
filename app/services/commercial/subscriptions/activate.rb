# frozen_string_literal: true

module Commercial
  module Subscriptions
    class Activate
      def call(subscription:, payment:)
        period_start = Time.current
        period_end = period_end_for(subscription)

        subscription.update!(
          status: "active",
          current_period_start: period_start,
          current_period_end: period_end,
          metadata: subscription.metadata.merge(
            "activated_payment_id" => payment.id,
            "activated_at" => period_start.iso8601
          )
        )

        EntitlementSynchronizer.new.call(subscription: subscription)

        Audit::Recorder.new.record!(
          action: "commercial.subscription.activated",
          resource: subscription,
          actor: nil,
          organisation: subscription.organisation,
          school: subscription.school,
          metadata: {
            payment_id: payment.id,
            solutions: subscription.solution_keys
          }
        )
      end

      private

      def period_end_for(subscription)
        item = subscription.items.first
        interval = item&.billing_interval || "term"
        count = 1
        case interval
        when "month" then count.month.from_now
        when "year" then count.year.from_now
        else 4.months.from_now # term ≈ billing period, not school calendar
        end
      end
    end
  end
end
