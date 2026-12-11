# frozen_string_literal: true

module Commercial
  # Configurable allowance definitions. Draft until owner approval — never hardcode
  # proposed free-plan quotas into operational enforcement.
  class AllowancePolicy < ApplicationRecord
    self.table_name = "commercial_allowance_policies"

    STATUSES = %w[draft active retired].freeze

    validates :code, :name, :scope, presence: true
    validates :code, uniqueness: true
    validates :status, inclusion: { in: STATUSES }

    def active?
      status == "active"
    end

    def unlimited_for?(dimension)
      return true if unlimited?

      limits.fetch(dimension.to_s, nil) == "unlimited"
    end

    def limit_for(dimension)
      return :unlimited if unlimited_for?(dimension)

      value = limits[dimension.to_s]
      value.nil? ? nil : value.to_i
    end
  end
end
