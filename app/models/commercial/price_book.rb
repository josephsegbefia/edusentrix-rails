# frozen_string_literal: true

module Commercial
  class PriceBook < ApplicationRecord
    self.table_name = "commercial_price_books"

    STATUSES = %w[draft published retired].freeze

    has_many :prices, class_name: "Commercial::Price", dependent: :restrict_with_exception, inverse_of: :price_book

    validates :code, :name, :market_code, :currency, presence: true
    validates :version, numericality: { only_integer: true, greater_than: 0 }
    validates :status, inclusion: { in: STATUSES }
    validates :code, uniqueness: { scope: :version }
    validate :no_overlapping_published_windows, if: -> { status == "published" }

    scope :published, -> { where(status: "published") }
    scope :draft, -> { where(status: "draft") }

    def published?
      status == "published"
    end

    def covers?(on: Date.current)
      return false unless published?

      (effective_from.blank? || effective_from <= on) &&
        (effective_to.blank? || effective_to >= on)
    end

    private

    def no_overlapping_published_windows
      siblings = self.class.published.where(market_code: market_code, currency: currency).where.not(id: id)
      siblings.find_each do |other|
        next unless windows_overlap?(other)

        errors.add(:base, "overlapping published price book for #{market_code}/#{currency}")
        break
      end
    end

    def windows_overlap?(other)
      a_from = effective_from || Date.new(1970, 1, 1)
      a_to = effective_to || Date.new(9999, 12, 31)
      b_from = other.effective_from || Date.new(1970, 1, 1)
      b_to = other.effective_to || Date.new(9999, 12, 31)
      a_from <= b_to && b_from <= a_to
    end
  end
end
