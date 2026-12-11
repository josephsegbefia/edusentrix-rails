# frozen_string_literal: true

module Commercial
  class SubscriptionItem < ApplicationRecord
    self.table_name = "commercial_subscription_items"

    belongs_to :subscription, class_name: "Commercial::Subscription", inverse_of: :items
    belongs_to :price, class_name: "Commercial::Price", optional: true

    validates :solution_key, :currency, :billing_interval, presence: true
    validates :unit_amount_minor, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
    validates :quantity, numericality: { only_integer: true, greater_than: 0 }
  end
end
