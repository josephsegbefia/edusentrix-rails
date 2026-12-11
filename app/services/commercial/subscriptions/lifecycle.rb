# frozen_string_literal: true

module Commercial
  module Subscriptions
    # Explicit transitions. Working policies (30-day trial, 14-day grace, prepaid)
    # are configurable; automatic grace entry and auto-renew mandates stay gated.
    class Lifecycle
      Error = Class.new(StandardError)
      Unavailable = Class.new(Error)

      def schedule_cancellation!(subscription:, at: nil)
        raise Unavailable, "not active" unless subscription.status.in?(%w[active trialing])

        effective = at || subscription.current_period_end || Time.current
        subscription.update!(status: "cancellation_scheduled", cancel_at: effective)
        subscription
      end

      def apply_scheduled_cancellation!(subscription:)
        raise Unavailable, "cancellation not scheduled" unless subscription.status == "cancellation_scheduled"
        raise Unavailable, "paid period not ended" if subscription.cancel_at.present? && subscription.cancel_at > Time.current

        cancel_now!(subscription: subscription)
      end

      def cancel_now!(subscription:)
        subscription.update!(status: "cancelled", canceled_at: Time.current)
        # Working policy: Core remains; commercial ops fail closed; historical read/export retained.
        EntitlementSynchronizer.new.revoke!(subscription: subscription, access_mode: "historical_readonly")
        subscription
      end

      def enter_grace!(subscription:)
        raise Unavailable, "grace period not activated" unless grace_enabled?
        raise Unavailable, "not eligible for grace" unless subscription.status.in?(%w[active cancellation_scheduled])

        ends = Time.current + grace_duration
        subscription.update!(
          status: "grace",
          metadata: subscription.metadata.merge("grace_ends_at" => ends.iso8601)
        )
        EntitlementSynchronizer.new.call(subscription: subscription)
        subscription
      end

      def expire!(subscription:)
        if grace_enabled? && subscription.status.in?(%w[active cancellation_scheduled])
          return enter_grace!(subscription: subscription)
        end

        if subscription.status == "grace"
          grace_ends = Time.zone.parse(subscription.metadata["grace_ends_at"].to_s) rescue nil
          raise Unavailable, "grace period still open" if grace_ends && grace_ends > Time.current
        end

        subscription.update!(status: "expired")
        EntitlementSynchronizer.new.revoke!(subscription: subscription, access_mode: "historical_readonly")
        subscription
      end

      def renew!(subscription:, payment:, price_policy: :retain_snapshot)
        raise Unavailable, "renewal requires verified payment" unless payment.verified?
        raise Unavailable, "payment invoice mismatch" unless payment.invoice.subscription_id == subscription.id
        raise Unavailable, "unsupported price policy" unless price_policy == :retain_snapshot

        # Renewals retain approved historical price snapshots on items — never silently
        # reprice from a newly published book.
        period_start = [ subscription.current_period_end, Time.current ].compact.max
        item = subscription.items.first
        interval = item&.billing_interval || "term"
        period_end =
          case interval
          when "month" then period_start + 1.month
          when "year" then period_start + 1.year
          else period_start + 4.months
          end

        subscription.update!(
          status: "active",
          current_period_start: period_start,
          current_period_end: period_end,
          cancel_at: nil,
          canceled_at: nil,
          metadata: subscription.metadata.merge(
            "renewed_payment_id" => payment.id,
            "renewed_at" => Time.current.iso8601,
            "price_policy" => price_policy.to_s
          )
        )
        EntitlementSynchronizer.new.call(subscription: subscription)
        subscription
      end

      def suspend!(subscription:, reason:)
        subscription.update!(status: "suspended", metadata: subscription.metadata.merge("suspend_reason" => reason))
        EntitlementSynchronizer.new.call(subscription: subscription)
        subscription
      end

      def reactivate!(subscription:)
        raise Unavailable, "reactivation requires verified payment / admin approval path"
      end

      def downgrade_at_renewal!(subscription:, remove_keys:)
        raise Unavailable, "not active" unless subscription.status == "active"

        subscription.update!(
          metadata: subscription.metadata.merge(
            "scheduled_downgrade_keys" => Array(remove_keys),
            "downgrade_effective" => "next_renewal"
          )
        )
        subscription
      end

      private

      def grace_enabled?
        ActiveModel::Type::Boolean.new.cast(ENV["COMMERCIAL_GRACE_ENABLED"]) == true
      end

      def grace_duration
        days = Integer(ENV.fetch("COMMERCIAL_GRACE_DAYS", "14"))
        days.days
      end
    end
  end
end
