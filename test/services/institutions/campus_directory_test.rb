# frozen_string_literal: true

require "test_helper"

module Institutions
  class CampusDirectoryTest < ActiveSupport::TestCase
    setup do
      @graph = build_org_graph!
      @school = @graph[:school_a1]
      @campus = @graph[:campus_a1_main]
      @graph[:campus_a1_east].update!(status: "suspended", location_label: "East")
    end

    test "stats and active tab" do
      scope = Campus.where(school_id: @school.id)
      directory = Institutions::CampusDirectory.new(scope: scope)
      assert_equal 2, directory.stats.find { |s| s.key == "total" }.value
      assert_equal 1, directory.stats.find { |s| s.key == "active" }.value

      active = Institutions::CampusDirectory.new(scope: scope, params: { tab: "active" })
      assert_equal 1, active.total_count
      assert_equal @campus.id, active.rows.first.campus.id
    end

    test "school filter and search" do
      @campus.update!(display_name: "Unique East Gate Campus", location_label: "East Gate")
      scope = Campus.where(school_id: [ @school.id, @graph[:school_a2].id ])
      filtered = Institutions::CampusDirectory.new(
        scope: scope,
        params: { school_id: @school.id.to_s, q: "Unique East Gate" }
      )
      assert_equal 1, filtered.total_count
      assert_equal @campus.id, filtered.rows.first.campus.id
      assert filtered.active_filter_chips.any? { |chip| chip[:label].start_with?("Search:") }
      assert filtered.active_filter_chips.any? { |chip| chip[:label].start_with?("School:") }
    end
  end
end
