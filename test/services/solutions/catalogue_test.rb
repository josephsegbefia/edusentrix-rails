# frozen_string_literal: true

require "test_helper"

module Solutions
  class CatalogueTest < ActiveSupport::TestCase
    test "lists twelve commercial solutions excluding core and konect" do
      assert_equal 12, Catalogue.all.size
      refute Catalogue.known?("core")
      refute Catalogue.known?("konect")
      assert Catalogue.known?("timetable")
      assert Catalogue.known?("learn")
    end

    test "planned solutions are not available for purchase" do
      Catalogue.keys.each do |key|
        refute Catalogue.available_for_purchase?(key)
        refute Catalogue.implemented?(key)
      end
    end
  end
end
