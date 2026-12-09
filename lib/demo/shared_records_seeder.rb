# frozen_string_literal: true

module Demo
  # DEPRECATED and DISABLED for owner-managed databases (ED2-04 modal redo).
  # Operational academic/people fabrications must not be auto-seeded.
  # Automated tests must use factories/fixtures in the isolated test database.
  class SharedRecordsSeeder
    class Disabled < StandardError; end

    def self.seed!(verbose: true)
      raise Disabled,
            "Demo::SharedRecordsSeeder is disabled. Do not fabricate institutional operational records. Use factories in the test DB only."
    end

    def initialize(verbose: true)
      @verbose = verbose
    end

    def seed!
      self.class.seed!(verbose: @verbose)
    end
  end
end
