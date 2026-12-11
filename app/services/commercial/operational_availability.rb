# frozen_string_literal: true

module Commercial
  # Seven-layer availability: implementation ∧ entitlement ∧ permission ∧ scope ∧
  # prerequisites ∧ allowance ∧ operation. Entitlement alone never unlocks ops.
  module OperationalAvailability
    module_function

    def available?(solution_key, organisation:, school: nil, actor_permission_allowed: false)
      return false unless ImplementationAvailability.implemented?(solution_key)
      return false unless Entitlements::Gate.enabled?(solution_key, organisation: organisation, school: school)
      return false unless actor_permission_allowed

      true
    end
  end
end
