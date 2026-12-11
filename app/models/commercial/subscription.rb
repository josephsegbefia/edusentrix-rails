# frozen_string_literal: true

module Commercial
  class Subscription < ApplicationRecord
    self.table_name = "commercial_subscriptions"

    # Canonical lifecycle states for ED2-06. Invoice/payment status stays separate.
    STATUSES = %w[
      pending_activation
      trialing
      active
      cancellation_scheduled
      grace
      expired
      suspended
      cancelled
      pending_reconciliation
    ].freeze

    belongs_to :billing_account, class_name: "Commercial::BillingAccount"
    belongs_to :organisation
    belongs_to :school, optional: true
    belongs_to :source_quote, class_name: "Commercial::Quote", optional: true
    has_many :items, class_name: "Commercial::SubscriptionItem", dependent: :destroy, inverse_of: :subscription
    has_many :invoices, class_name: "Commercial::Invoice", dependent: :nullify

    validates :status, inclusion: { in: STATUSES }
    validates :scope_type, inclusion: { in: %w[school organisation] }

    scope :commercially_active, -> { where(status: %w[active cancellation_scheduled grace trialing]) }

    def active_access?
      %w[active cancellation_scheduled grace trialing].include?(status)
    end

    def solution_keys
      items.map(&:solution_key)
    end
  end
end
