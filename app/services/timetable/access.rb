# frozen_string_literal: true

module Timetable
  # Configuration workspace access.
  # Operational/commercial availability remains planned until acceptance.
  # Test-only bypass never marks Timetable purchasable or implemented.
  module Access
    module_function

    def configuration_accessible?(organisation:, school:)
      return true if Entitlements::Gate.enabled?("timetable", organisation: organisation, school: school)
      return true if test_bypass?

      false
    end

    def test_bypass?
      return true if Rails.env.test?
      return true if ENV["EDUSENTRIX_TIMETABLE_CONFIG_TEST_BYPASS"].to_s == "1"

      false
    end

    def commercially_available?
      Commercial::OperationalAvailability.available?("timetable")
    rescue StandardError
      false
    end
  end
end
