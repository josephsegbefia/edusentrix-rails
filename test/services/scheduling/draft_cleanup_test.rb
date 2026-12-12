# frozen_string_literal: true

require "test_helper"

class Scheduling::DraftCleanupTest < ActiveSupport::TestCase
  include PlatformFixtureHelper

  setup do
    @graph = build_org_graph!
    @school = @graph[:school_a1]
    @org = @graph[:org_a]
    @actor = create_user!(name: "Cleanup Admin", email: "cleanup-#{SecureRandom.hex(4)}@example.com")
    Institutions::EducationLevelSeeder.seed_for_school!(@school)
    @level = @school.education_levels.where(status: "active").order(:position).first
  end

  test "discards unfinished setup sessions without touching institutional records" do
    session = SchedulingSetupSession.create!(
      organisation: @org, school: @school, actor: @actor, status: "in_progress",
      current_question: "q.opens_closes", answers: { "q.approach" => { "value" => "structured" } }, metadata: {}
    )
    schools_before = School.count

    result = Scheduling::DraftCleanup.new(school: @school, actor: @actor).call
    assert_includes result.removed_sessions.map { |r| r[:id] }, session.id
    assert_not SchedulingSetupSession.exists?(session.id)
    assert_equal schools_before, School.count
  end

  test "discards draft routine with intervals and assignments" do
    routine = Scheduling::RoutineFactory.new(school: @school, actor: @actor).create_draft!(
      Scheduling::EditorDocument.blank(
        "name" => "Temp draft",
        "education_level_ids" => [ @level.id ],
        "weekdays" => [ 1, 2, 3, 4, 5 ],
        "teaching_starts_at" => "08:00",
        "teaching_ends_at" => "12:00",
        "ordinary_lesson_minutes" => 40
      )
    )
    assert routine.intervals.any?
    assert routine.assignments.any?

    Scheduling::RoutineLifecycle.new(routine: routine, actor: @actor).discard_draft!
    assert_not SchedulingRoutine.exists?(routine.id)
    assert_equal 0, SchedulingRoutineInterval.where(routine_id: routine.id).count
    assert_equal 0, SchedulingRoutineAssignment.where(routine_id: routine.id).count
  end

  test "refuses to discard active routines" do
    routine = Scheduling::RoutineFactory.new(school: @school, actor: @actor).create_draft!(
      Scheduling::EditorDocument.blank(
        "name" => "Keep active",
        "all_levels" => true,
        "weekdays" => [ 1 ],
        "teaching_starts_at" => "08:00",
        "teaching_ends_at" => "12:00",
        "ordinary_lesson_minutes" => 40
      )
    )
    Scheduling::RoutineLifecycle.new(routine: routine, actor: @actor).confirm!
    assert_equal "active", routine.reload.status

    assert_raises(Scheduling::RoutineLifecycle::InvalidState) do
      Scheduling::RoutineLifecycle.new(routine: routine, actor: @actor).discard_draft!
    end
    assert SchedulingRoutine.exists?(routine.id)
  end
end
