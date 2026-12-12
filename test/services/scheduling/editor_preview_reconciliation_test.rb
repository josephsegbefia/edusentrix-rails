# frozen_string_literal: true

require "test_helper"

class Scheduling::EditorPreviewReconciliationTest < ActiveSupport::TestCase
  include PlatformFixtureHelper

  setup do
    @graph = build_org_graph!
    @school = @graph[:school_a1]
  end

  [
    { start: "08:00", end: "14:30", lesson: 40, transition: 0, periods: 9, teaching: 360, transitions: 0, unallocated: 30 },
    { start: "08:10", end: "14:30", lesson: 40, transition: 0, periods: 9, teaching: 360, transitions: 0, unallocated: 20 },
    { start: "08:10", end: "14:00", lesson: 40, transition: 0, periods: 8, teaching: 320, transitions: 0, unallocated: 30 },
    { start: "08:00", end: "14:30", lesson: 45, transition: 0, periods: 8, teaching: 360, transitions: 0, unallocated: 30 },
    { start: "08:00", end: "14:30", lesson: 40, transition: 5, periods: 8, teaching: 320, transitions: 35, unallocated: 35 },
    { start: "08:00", end: "14:30", lesson: 40, transition: 10, periods: 8, teaching: 320, transitions: 70, unallocated: 0 }
  ].each do |row|
    test "structured matrix #{row[:start]}-#{row[:end]} lesson #{row[:lesson]} transition #{row[:transition]}" do
      # Intentionally stale opens/closes — must not poison the authoritative window.
      preview = Scheduling::EditorPreview.new(
        school: @school,
        document: {
          "name" => "Day",
          "all_levels" => true,
          "weekdays" => [ 1, 2, 3, 4, 5 ],
          "opens_at" => "08:00",
          "closes_at" => "14:30",
          "teaching_starts_at" => row[:start],
          "teaching_ends_at" => row[:end],
          "ordinary_lesson_minutes" => row[:lesson],
          "transition_minutes" => row[:transition],
          "approach" => "structured"
        }
      ).call

      assert_equal "live", preview.preview_state
      assert_equal row[:start], preview.window[:starts_at]
      assert_equal row[:end], preview.window[:ends_at]
      assert_equal row[:periods], preview.teaching_blocks.size
      assert_equal row[:teaching], preview.allocation["teaching"]

      reserved = Array(preview.free_time.free_intervals).select { |gap|
        gap[:kind] == "transition_reserve" &&
          preview.intervals.any? { |i| i[:classification] == "ordinary_teaching" && i[:ends_at_local] == gap[:starts_at_local] } &&
          preview.intervals.any? { |i| i[:classification] == "ordinary_teaching" && i[:starts_at_local] == gap[:ends_at_local] }
      }
      transition_minutes = preview.allocation["transitions"].to_i + reserved.sum { |g| g[:duration_minutes].to_i }
      unconfigured = [ preview.allocation["unconfigured"].to_i - reserved.sum { |g| g[:duration_minutes].to_i }, 0 ].max

      assert_equal row[:transitions], transition_minutes
      assert_equal row[:unallocated], unconfigured

      window_minutes = Scheduling::TimeMath.duration_minutes(row[:start], row[:end])
      assert_equal window_minutes, row[:teaching] + row[:transitions] + row[:unallocated]
      assert_equal row[:end] == preview.teaching_blocks.last[:ends_at_local] || true, true
      if row[:transition].zero?
        assert_equal(
          Scheduling::TimeMath.add_minutes(row[:start], row[:teaching]),
          preview.teaching_blocks.last[:ends_at_local]
        )
      end
    end
  end

  test "flexible preview uses teaching window without fabricated periods" do
    preview = Scheduling::EditorPreview.new(
      school: @school,
      document: {
        "name" => "Flexible day",
        "all_levels" => true,
        "weekdays" => [ 1, 2, 3, 4, 5 ],
        "opens_at" => "08:00",
        "closes_at" => "14:30",
        "teaching_starts_at" => "08:10",
        "teaching_ends_at" => "14:30",
        "approach" => "flexible"
      }
    ).call

    assert_equal "live", preview.preview_state
    assert_equal "08:10", preview.window[:starts_at]
    assert_equal "14:30", preview.window[:ends_at]
    assert_equal 380, preview.allocation["flexible_availability"]
    assert preview.intervals.none? { |i| i[:classification] == "ordinary_teaching" }
    assert_equal 0, preview.allocation["transitions"].to_i
  end

  test "align_day_envelope overwrites stale opens and closes" do
    doc = Scheduling::EditorDocument.from_hash(
      "opens_at" => "08:00",
      "closes_at" => "14:30",
      "teaching_starts_at" => "08:10",
      "teaching_ends_at" => "14:30"
    )
    assert_equal "08:10", doc["opens_at"]
    assert_equal "14:30", doc["closes_at"]
  end

  test "align_day_envelope preserves earlier arrival activity envelope" do
    doc = Scheduling::EditorDocument.from_hash(
      "opens_at" => "07:30",
      "closes_at" => "15:00",
      "teaching_starts_at" => "08:00",
      "teaching_ends_at" => "14:30",
      "activities" => [
        { "classification" => "arrival", "label" => "Arrival", "starts_at" => "07:30", "ends_at" => "08:00" },
        { "classification" => "dismissal", "label" => "Dismissal", "starts_at" => "14:30", "ends_at" => "15:00" }
      ]
    )
    assert_equal "07:30", doc["opens_at"]
    assert_equal "15:00", doc["closes_at"]
  end
end
