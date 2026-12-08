ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"
require_relative "support/platform_fixture_helper"

module ActiveSupport
  class TestCase
    # Run tests in parallel with specified workers
    parallelize(workers: :number_of_processors)

    parallelize_setup do |worker|
      # Isolate Active Storage disk roots per parallel worker.
      root = Rails.root.join("tmp/storage/test-worker-#{worker}")
      FileUtils.mkdir_p(root)
      ActiveStorage::Blob.service.instance_variable_set(:@root, root)
    end

    # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
    fixtures :all

    include PlatformFixtureHelper

    setup do
      Current.reset
    end

    teardown do
      Current.reset
    end
  end
end


