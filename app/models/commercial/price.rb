# frozen_string_literal: true

module Commercial
  class Price < ApplicationRecord
    self.table_name = "commercial_prices"

    SIZE_BANDS = %w[up_to_200 from_201_to_500 from_501_to_1000 custom_quote].freeze
    INTERVALS = %w[month term year].freeze
    MODELS = %w[flat per_learner].freeze

    belongs_to :price_book, class_name: "Commercial::PriceBook", inverse_of: :prices

    validates :solution_key, presence: true
    validates :size_band, inclusion: { in: SIZE_BANDS }
    validates :billing_interval, inclusion: { in: INTERVALS }
    validates :interval_count, numericality: { only_integer: true, greater_than: 0 }
    validates :unit_amount_minor, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
    validates :pricing_model, inclusion: { in: MODELS }
    validate :solution_known

    def money
      Money.new(unit_amount_minor, currency: price_book.currency)
    end

    def snapshot
      {
        price_id: id,
        price_book_id: price_book_id,
        price_book_code: price_book.code,
        price_book_version: price_book.version,
        solution_key: solution_key,
        size_band: size_band,
        billing_interval: billing_interval,
        interval_count: interval_count,
        unit_amount_minor: unit_amount_minor,
        currency: price_book.currency,
        pricing_model: pricing_model,
        market_code: price_book.market_code
      }
    end

    private

    def solution_known
      return if Solutions::Catalogue.known?(solution_key)

      errors.add(:solution_key, "unknown")
    end
  end
end
