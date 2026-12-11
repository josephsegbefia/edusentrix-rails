# frozen_string_literal: true

module Commercial
  class Promotion < ApplicationRecord
    self.table_name = "commercial_promotions"

    STATUSES = %w[draft active retired].freeze
    TYPES = %w[percent_off amount_off trial coupon introductory pilot special_pricing].freeze

    validates :code, :name, :promotion_type, presence: true
    validates :code, uniqueness: true
    validates :status, inclusion: { in: STATUSES }
    validates :promotion_type, inclusion: { in: TYPES }

    def active_now?(at: Time.current)
      return false unless status == "active"
      return false if starts_at.present? && starts_at > at
      return false if ends_at.present? && ends_at < at
      return false if redemption_limit.present? && redemption_count >= redemption_limit

      true
    end
  end
end
