# frozen_string_literal: true

require "test_helper"

class Scheduling::EditorPreviewTest < ActiveSupport::TestCase
  include PlatformFixtureHelper

  setup do
    @graph = build_org_graph!
    @school = @graph[:school_a1]
  end

  test "live preview composes teaching periods" do
    preview = Scheduling::EditorPreview.new(
      school: @school,
      document: {
        "name" => "Day",
        "all_levels" => true,
        "weekdays" => [ 1, 2, 3, 4, 5 ],
        "teaching_starts_at" => "08:00",
        "teaching_ends_at" => "12:00",
        "ordinary_lesson_minutes" => 40,
        "transition_minutes" => 0
      }
    ).call
    assert_equal "live", preview.preview_state
    assert preview.intervals.any? { |i| i[:classification].to_s == "ordinary_teaching" || i["classification"] == "ordinary_teaching" }
  end

  test "invalid window returns findings without raising" do
    preview = Scheduling::EditorPreview.new(
      school: @school,
      document: {
        "name" => "Day",
        "all_levels" => true,
        "weekdays" => [ 1 ],
        "teaching_starts_at" => "06:30",
        "teaching_ends_at" => "06:00",
        "ordinary_lesson_minutes" => 40
      }
    ).call
    assert_equal "invalid", preview.preview_state
    assert preview.intervals.empty?
    assert preview.findings.any?(&:error?)
  end
end
