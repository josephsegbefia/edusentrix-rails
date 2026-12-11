# frozen_string_literal: true

module Commercial
  class Product < ApplicationRecord
    self.table_name = "commercial_products"

    PUBLICATION = %w[draft published retired].freeze
    PURCHASE = %w[unavailable discovery purchasable].freeze

    validates :solution_key, presence: true, uniqueness: true
    validates :publication_status, inclusion: { in: PUBLICATION }
    validates :purchase_status, inclusion: { in: PURCHASE }
    validate :solution_key_known

    scope :published, -> { where(publication_status: "published") }

    def catalogue_entry
      Solutions::Catalogue.fetch(solution_key)
    end

    def implemented?
      Commercial::ImplementationAvailability.implemented?(solution_key)
    end

    def purchasable?
      publication_status == "published" &&
        purchase_status == "purchasable" &&
        implemented?
    end

    def discovery_only?
      purchase_status == "discovery" || !implemented?
    end

    private

    def solution_key_known
      return if Solutions::Catalogue.known?(solution_key)

      errors.add(:solution_key, "is not a canonical commercial solution")
    end
  end
end
