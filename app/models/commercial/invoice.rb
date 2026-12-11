# frozen_string_literal: true

module Commercial
  class Invoice < ApplicationRecord
    self.table_name = "commercial_invoices"

    STATUSES = %w[draft open paid void pending_reconciliation].freeze

    belongs_to :billing_account, class_name: "Commercial::BillingAccount"
    belongs_to :organisation
    belongs_to :school, optional: true
    belongs_to :subscription, class_name: "Commercial::Subscription", optional: true
    belongs_to :quote, class_name: "Commercial::Quote", optional: true
    has_many :payments, class_name: "Commercial::Payment", dependent: :restrict_with_exception

    validates :invoice_number, :currency, presence: true
    validates :invoice_number, uniqueness: true
    validates :status, inclusion: { in: STATUSES }
    validates :subtotal_minor, :total_minor, numericality: { only_integer: true, greater_than_or_equal_to: 0 }

    before_update :prevent_finalized_mutation

    def outstanding_minor
      total_minor - amount_paid_minor
    end

    def paid?
      status == "paid"
    end

    def finalized?
      finalized_at.present? || %w[open paid void pending_reconciliation].include?(status)
    end

    private

    def prevent_finalized_mutation
      return unless finalized_at_was.present? || status_was.in?(%w[open paid void])

      immutable = %w[subtotal_minor discount_minor tax_minor total_minor currency line_items price_snapshots invoice_number]
      changed = immutable.select { |attr| will_save_change_to_attribute?(attr) }
      return if changed.empty?

      errors.add(:base, "finalized invoice cannot alter #{changed.join(', ')}")
      throw :abort
    end
  end
end
