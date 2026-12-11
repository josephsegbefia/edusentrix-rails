# frozen_string_literal: true

module Commercial
  # Extends Solutions::Catalogue with commercial publication/purchase state.
  # Does not replace the canonical product identity catalogue.
  class ProductCatalogue
    State = Data.define(
      :key, :entry, :publication_status, :purchase_status,
      :implemented, :purchasable, :marketplace_state
    )

    class << self
      def ensure_rows!
        Solutions::Catalogue.keys.each do |key|
          Product.find_or_create_by!(solution_key: key) do |product|
            product.publication_status = "draft"
            product.purchase_status = "discovery"
            product.regional_availability = "global"
            product.metadata = { source: "ed2-06-catalogue" }
          end
        end
      end

      def state_for(key, entitlements: [], interests: [], subscriptions: [])
        entry = Solutions::Catalogue.fetch(key)
        product = Product.find_by(solution_key: key)
        implemented = ImplementationAvailability.implemented?(key)
        entitled = Array(entitlements).include?(key)
        interested = Array(interests).include?(key)
        subscription = Array(subscriptions).find { |sub| sub.solution_keys.include?(key) }

        purchasable = product&.purchasable? == true
        marketplace_state = resolve_marketplace_state(
          entry: entry,
          product: product,
          implemented: implemented,
          entitled: entitled,
          interested: interested,
          subscription: subscription,
          purchasable: purchasable
        )

        State.new(
          key,
          entry,
          product&.publication_status || "draft",
          product&.purchase_status || "unavailable",
          implemented,
          purchasable,
          marketplace_state
        )
      end

      def all_states(**opts)
        Solutions::Catalogue.keys.map { |key| state_for(key, **opts) }
      end

      private

      def resolve_marketplace_state(entry:, product:, implemented:, entitled:, interested:, subscription:, purchasable:)
        return "included_with_core" if entry.key == "core" # defensive; Core is not in catalogue
        return "active" if entitled && subscription&.status == "active"
        return "trial_active" if subscription&.status == "trialing"
        return "renewal_due" if subscription&.status == "cancellation_scheduled"
        return "expired" if subscription&.status == "expired" || (entitled == false && subscription&.status == "cancelled")
        return "available_to_subscribe" if purchasable
        return "interest_saved" if interested
        return "coming_soon" unless implemented
        return "explore" if product.nil? || product.purchase_status == "discovery"

        "explore"
      end
    end
  end
end
