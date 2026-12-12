# frozen_string_literal: true

require "test_helper"

class Scheduling::RoutineFactoryTest < ActiveSupport::TestCase
  include PlatformFixtureHelper

  setup do
    @graph = build_org_graph!
    @school = @graph[:school_a1]
    @user = create_user!(name: "Factory Admin", email: "factory-#{SecureRandom.hex(4)}@example.com")
    @level = @school.education_levels.where(status: "active").order(:position).first ||
             EducationLevel.create!(
               organisation: @school.organisation,
               school: @school,
               country_code: "GH",
               key: "p1-rf-#{SecureRandom.hex(2)}",
               name: "Primary 1",
               band: "primary",
               status: "active",
               position: 1
             )
  end

  test "create_draft persists intervals and assignments" do
    doc = Scheduling::EditorDocument.blank(
      "name" => "Primary regular",
      "all_levels" => false,
      "education_level_ids" => [ @level.id ],
      "weekdays" => [ 1, 2, 3, 4, 5 ],
      "teaching_starts_at" => "08:00",
      "teaching_ends_at" => "14:30",
      "ordinary_lesson_minutes" => 40,
      "transition_minutes" => 5
    )
    routine = Scheduling::RoutineFactory.new(school: @school, actor: @user).create_draft!(doc)
    assert_equal "draft", routine.status
    assert routine.intervals.any?
    assert routine.assignments.active.any?
    assert_equal "visual_r1", routine.metadata["editor_mode"]
  end

  test "create_draft rejects invalid window" do
    doc = Scheduling::EditorDocument.blank(
      "name" => "Broken",
      "all_levels" => true,
      "weekdays" => [ 1 ],
      "teaching_starts_at" => "06:30",
      "teaching_ends_at" => "06:00",
      "ordinary_lesson_minutes" => 40
    )
    assert_raises(ArgumentError) do
      Scheduling::RoutineFactory.new(school: @school, actor: @user).create_draft!(doc)
    end
  end
end
