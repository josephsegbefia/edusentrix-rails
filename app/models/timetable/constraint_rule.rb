# frozen_string_literal: true

module Timetable
  class ConstraintRule < ApplicationRecord
    self.table_name = "timetable_constraint_rules"

    belongs_to :organisation
    belongs_to :school
    belongs_to :calendar, class_name: "Timetable::Calendar", optional: true

    validates :code, :severity, :status, presence: true
    validates :severity, inclusion: { in: %w[hard soft] }
    validate :known_constraint_code
    validate :severity_matches_registry

    private

    def known_constraint_code
      Timetable::Constraints::Registry.fetch(code)
    rescue KeyError
      errors.add(:code, "is not a registered constraint")
    end

    def severity_matches_registry
      rule = Timetable::Constraints::Registry.fetch(code)
      return if rule.severity == severity

      # Never allow silently treating a hard constraint as soft.
      errors.add(:severity, "cannot change registry severity for #{code} (#{rule.severity})")
    rescue KeyError
      nil
    end
  end
end
