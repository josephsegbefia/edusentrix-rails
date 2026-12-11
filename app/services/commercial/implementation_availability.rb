# frozen_string_literal: true

module Commercial
  # Distinguishes catalogue identity from actual implementation readiness.
  # Test-only overrides never leak into production or development defaults.
  module ImplementationAvailability
    module_function

    def implemented?(solution_key)
      key = solution_key.to_s
      return true if Solutions::Catalogue.implemented?(key)
      return true if Rails.env.test? && test_overrides.include?(key)

      false
    end

    def register_test_override!(solution_key)
      raise "test overrides only" unless Rails.env.test?

      test_overrides << solution_key.to_s
    end

    def clear_test_overrides!
      test_overrides.clear
    end

    def test_overrides
      @test_overrides ||= Set.new
    end
  end
end
