# frozen_string_literal: true

module Commercial
  class Quote < ApplicationRecord
    self.table_name = "commercial_quotes"

    STATUSES = %w[open accepted expired superseded].freeze
    SIZE_BASES = %w[declared measured approved_contractual].freeze

    belongs_to :billing_account, class_name: "Commercial::BillingAccount"
    belongs_to :organisation
    belongs_to :school, optional: true
    belongs_to :price_book, class_name: "Commercial::PriceBook"
    belongs_to :actor, class_name: "User", optional: true

    validates :currency, :size_basis, :size_band, :billing_interval, :expires_at, presence: true
    validates :status, inclusion: { in: STATUSES }
    validates :size_basis, inclusion: { in: SIZE_BASES }
    validates :subtotal_minor, :total_minor, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
    validate :immutable_totals_match_lines, on: :create

    def usable?
      status == "open" && expires_at > Time.current
    end

    def total_money
      Money.new(total_minor, currency: currency)
    end

    def mark_expired!
      update!(status: "expired") if status == "open" && expires_at <= Time.current
    end

    private

    def immutable_totals_match_lines
      computed = Array(line_items).sum { |line| line.fetch("amount_minor").to_i }
      errors.add(:subtotal_minor, "does not match line items") if computed != subtotal_minor
      expected_total = subtotal_minor - discount_minor + tax_minor
      errors.add(:total_minor, "does not match components") if expected_total != total_minor
    end
  end
end
