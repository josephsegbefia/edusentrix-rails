# frozen_string_literal: true

require "test_helper"

module Institutions
  class SchoolDirectoryTest < ActiveSupport::TestCase
    setup do
      @graph = build_org_graph!
      @org = @graph[:org_a]
      @school = @graph[:school_a1]
    end

    test "stats and rows reflect visible schools" do
      directory = Institutions::SchoolDirectory.new(scope: @org.schools)
      assert_equal 3, directory.stats.find { |s| s.key == "total" }.value
      assert_equal 3, directory.stats.find { |s| s.key == "campuses" }.value
      assert_equal 2, directory.stats.find { |s| s.key == "active" }.value
      assert_includes directory.rows.map { |r| r.school.id }, @school.id
      a1_row = directory.rows.find { |r| r.school.id == @school.id }
      assert_equal 2, a1_row.campus_count
    end

    test "tabs and classification filter" do
      suspended = Institutions::SchoolDirectory.new(scope: @org.schools, params: { tab: "suspended" })
      assert_equal 1, suspended.total_count
      assert_equal @graph[:suspended_school].id, suspended.rows.first.school.id

      primary = Institutions::SchoolDirectory.new(scope: @org.schools, params: { classification: "primary" })
      assert_equal 1, primary.total_count
      assert_equal "primary", primary.classification
      assert_equal @school.id, primary.rows.first.school.id
    end

    test "search matches display name" do
      directory = Institutions::SchoolDirectory.new(scope: @org.schools, params: { q: "School A1" })
      assert_equal [ @school.id ], directory.rows.map { |r| r.school.id }
    end
  end
end
