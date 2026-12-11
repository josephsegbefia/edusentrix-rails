# frozen_string_literal: true

module Commercial
  class Bundle < ApplicationRecord
    self.table_name = "commercial_bundles"

    STATUSES = %w[draft published retired].freeze
    MODES = %w[fixed percent].freeze

    validates :code, :name, presence: true
    validates :code, uniqueness: true
    validates :status, inclusion: { in: STATUSES }
    validates :pricing_mode, inclusion: { in: MODES }
    validate :solution_keys_canonical
    validate :no_duplicate_solutions

    scope :published, -> { where(status: "published") }

    def published?
      status == "published"
    end

    def keys
      Array(solution_keys).map(&:to_s)
    end

    private

    def solution_keys_canonical
      keys.each do |key|
        next if Solutions::Catalogue.known?(key)

        errors.add(:solution_keys, "contains unknown product #{key}")
      end
    end

    def no_duplicate_solutions
      return if keys.uniq.size == keys.size

      errors.add(:solution_keys, "must not contain duplicates")
    end
  end
end
