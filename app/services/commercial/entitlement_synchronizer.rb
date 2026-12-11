# frozen_string_literal: true

module Commercial
  # Synchronizes commercial subscription items into SolutionEntitlement records.
  # Does not grant authorization or implementation availability.
  class EntitlementSynchronizer
    ACCESS_MODES = %w[full historical_readonly export_only none].freeze

    def call(subscription:)
      subscription.items.each do |item|
        # Unimplemented products may receive a commercial entitlement row for lifecycle
        # testing, but Entitlements::Gate + Capabilities still require implementation
        # for operational availability (see OperationalAvailability).
        entitlement = SolutionEntitlement.find_or_initialize_by(
          organisation_id: subscription.organisation_id,
          school_id: subscription.school_id,
          solution_key: item.solution_key
        )

        entitlement.status = subscription.active_access? ? "active" : map_status(subscription.status)
        entitlement.subscription_id = subscription.id
        entitlement.source = "subscription"
        entitlement.starts_at = subscription.current_period_start
        entitlement.ends_at = subscription.current_period_end
        entitlement.access_mode = subscription.active_access? ? "full" : historical_mode_for(subscription)
        entitlement.save!
      end
    end

    def revoke!(subscription:, access_mode: "historical_readonly")
      SolutionEntitlement.where(subscription_id: subscription.id).find_each do |entitlement|
        entitlement.update!(
          status: "expired",
          access_mode: access_mode,
          ends_at: Time.current
        )
      end
    end

    private

    def map_status(subscription_status)
      case subscription_status
      when "suspended" then "suspended"
      when "cancelled", "expired" then "expired"
      else "suspended"
      end
    end

    def historical_mode_for(subscription)
      # Historical commercial data access remains OPEN — default fail-closed to none for
      # commercial operations; Core records are untouched.
      return "none" if subscription.status.in?(%w[cancelled expired])

      "historical_readonly"
    end
  end
end
