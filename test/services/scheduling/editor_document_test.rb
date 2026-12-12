# frozen_string_literal: true

require "test_helper"

class Scheduling::EditorDocumentTest < ActiveSupport::TestCase
  test "validate requires name days scope and teaching window" do
    findings = Scheduling::EditorDocument.validate(
      "name" => "",
      "weekdays" => [],
      "operating_days" => [],
      "all_levels" => false,
      "education_level_ids" => [],
      "teaching_starts_at" => nil,
      "teaching_ends_at" => nil,
      "ordinary_lesson_minutes" => 40
    )
    codes = findings.map(&:code)
    assert_includes codes, "name_required"
    assert_includes codes, "days_required"
    assert_includes codes, "scope_required"
    assert_includes codes, "teaching_start_required"
  end

  test "validate rejects inverted teaching window without raising" do
    findings = Scheduling::EditorDocument.validate(
      "name" => "Primary",
      "all_levels" => true,
      "weekdays" => [ 1, 2, 3, 4, 5 ],
      "teaching_starts_at" => "06:30",
      "teaching_ends_at" => "06:00",
      "ordinary_lesson_minutes" => 40
    )
    assert findings.any? { |f| f.code == "invalid_window_order" }
  end

  test "composer_input maps relative and fixed activities" do
    input = Scheduling::EditorDocument.composer_input(
      "approach" => "structured",
      "teaching_starts_at" => "08:00",
      "teaching_ends_at" => "14:00",
      "ordinary_lesson_minutes" => 40,
      "activities" => [
        { "classification" => "break", "after_period" => 2, "duration_minutes" => 15, "placement_rule" => "relative_after_period", "label" => "Break" },
        { "classification" => "assembly", "starts_at" => "08:00", "ends_at" => "08:20", "label" => "Assembly" }
      ]
    )
    assert_equal 1, input.relative_activities.size
    assert_equal 1, input.fixed_activities.size
  end
end
