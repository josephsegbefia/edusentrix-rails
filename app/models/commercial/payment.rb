# frozen_string_literal: true

module Commercial
  class Payment < ApplicationRecord
    self.table_name = "commercial_payments"

    STATUSES = %w[initiated pending verified failed mismatched cancelled].freeze
    ENVIRONMENTS = %w[test live recorded].freeze

    belongs_to :invoice, class_name: "Commercial::Invoice"
    belongs_to :organisation

    validates :provider, :currency, :idempotency_key, :environment, presence: true
    validates :idempotency_key, uniqueness: true
    validates :status, inclusion: { in: STATUSES }
    validates :environment, inclusion: { in: ENVIRONMENTS }
    validates :amount_minor, numericality: { only_integer: true, greater_than: 0 }

    def verified?
      status == "verified" && verified_at.present?
    end

    def live?
      environment == "live"
    end
  end
end
