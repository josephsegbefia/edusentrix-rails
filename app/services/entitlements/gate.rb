# frozen_string_literal: true

module Entitlements
  # Fail-closed commercial entitlement boundary (ED2-02C foundation).
  # Full subscription lifecycle remains ED2-06.
  class Gate
    DOMAIN_TO_SOLUTION = {
      "finance" => "finance",
      "academics" => "academics",
      "timetable" => "timetable",
      "connect" => "connect",
      "attendance" => "attendance",
      "admissions" => "admissions",
      "teaching" => "teaching",
      "workforce" => "workforce",
      "library" => "library",
      "commerce" => "commerce",
      "learn" => "learn",
      "intelligence" => "intelligence",
      "commercial" => "commercial",
      "core" => nil,
      "platform" => nil
    }.freeze

    def self.allows?(permission_key, organisation: nil, school: nil)
      new.allows?(permission_key, organisation: organisation, school: school)
    end

    def self.enabled?(solution_key, organisation:, school: nil)
      new.enabled?(solution_key, organisation: organisation, school: school)
    end

    def allows?(permission_key, organisation: nil, school: nil)
      return false if permission_key.blank?
      return false unless Authorization::PermissionCatalogue.known?(permission_key)

      permission = Authorization::PermissionCatalogue.fetch(permission_key)
      solution_key = DOMAIN_TO_SOLUTION.fetch(permission.domain) do
        return false # unknown domain → fail closed
      end
      return true if solution_key.nil? # core / platform

      enabled?(solution_key, organisation: organisation, school: school)
    end

    def enabled?(solution_key, organisation:, school: nil)
      return false if organisation.blank?
      return false unless SolutionEntitlement::SOLUTION_KEYS.include?(solution_key)

      scope = SolutionEntitlement.active.where(organisation_id: organisation.id, solution_key: solution_key)
      return scope.exists? if school.blank?

      scope.where(school_id: [ nil, school.id ]).exists?
    end
  end
end
