# frozen_string_literal: true

require "test_helper"

class Workspace::SchoolWeek::RoutinesCombinationBoundaryTest < ActionDispatch::IntegrationTest
  include PlatformFixtureHelper

  setup do
    @graph = build_org_graph!
    @school = @graph[:school_a1]
    @user = create_user!(name: "Boundary Owner", email: "boundary-#{SecureRandom.hex(4)}@example.com")
    @membership = create_membership!(
      user: @user,
      organisation: @graph[:org_a],
      scope_type: "school",
      school: @school,
      roles: %w[school_owner]
    )
    sign_in_as!(@user, @membership)
    Institutions::EducationLevelSeeder.seed_for_school!(@school)
    @level = @school.education_levels.where(status: "active").order(:position, :name).first
    @routine = Scheduling::RoutineFactory.new(school: @school, actor: @user).create_draft!(
      Scheduling::EditorDocument.blank(
        "name" => "Boundary draft",
        "approach" => "structured",
        "all_levels" => false,
        "education_level_ids" => [ @level.id ],
        "weekdays" => [ 1, 2, 3, 4, 5 ],
        "teaching_starts_at" => "08:10",
        "teaching_ends_at" => "14:30",
        "ordinary_lesson_minutes" => 40,
        "transition_minutes" => 0,
        "combined_units" => [ [ 1, 2 ] ]
      )
    )
  end

  test "combine and split member routes are removed" do
    assert_raises(NameError) { combine_workspace_school_week_routine_path(@routine) }
    assert_raises(NameError) { split_workspace_school_week_routine_path(@routine) }

    post "/workspace/school_week/routines/#{@routine.id}/combine", params: { units: [ 1, 2 ], lock_version: @routine.lock_version }
    assert_response :not_found

    post "/workspace/school_week/routines/#{@routine.id}/split", params: { unit: 1, lock_version: @routine.lock_version }
    assert_response :not_found
  end

  test "update ignores manipulated combined_units and combined_units_json" do
    patch workspace_school_week_routine_path(@routine), params: {
      lock_version: @routine.lock_version,
      schedule: {
        name: "Boundary draft",
        approach: "structured",
        all_levels: "false",
        education_level_ids: [ @level.id ],
        teaching_starts_at: "08:10",
        teaching_ends_at: "14:30",
        ordinary_lesson_minutes: 40,
        transition_minutes: 0,
        weekdays: [ 1, 2, 3, 4, 5 ],
        combined_units: [ [ 1, 2, 3 ] ]
      },
      combined_units_json: [ [ 1, 2 ] ].to_json,
      activities_json: [].to_json
    }

    assert_response :redirect
    @routine.reload
    doc = @routine.metadata.fetch("editor_document")
    assert_equal [], doc["combined_units"]
  end

  test "preview ignores combined_units_json and keeps ordinary separate periods" do
    post preview_workspace_school_week_routine_path(@routine), params: {
      lock_version: @routine.lock_version,
      schedule: {
        name: "Boundary draft",
        approach: "structured",
        all_levels: "false",
        education_level_ids: [ @level.id ],
        teaching_starts_at: "08:10",
        teaching_ends_at: "14:30",
        ordinary_lesson_minutes: 40,
        transition_minutes: 0,
        weekdays: [ 1, 2, 3, 4, 5 ]
      },
      combined_units_json: [ [ 1, 2 ] ].to_json,
      activities_json: [].to_json
    }, as: :turbo_stream

    assert_response :success
    assert_includes @response.body, "08:10–08:50"
    assert_includes @response.body, "08:50–09:30"
    assert_not_includes @response.body, "08:10–09:30"
    assert_not_includes @response.body, "periodSelect"
    assert_includes @response.body, "Unallocated time"
    assert_includes @response.body, "14:10–14:30"
  end

  test "editor document from_hash always clears combined_units" do
    doc = Scheduling::EditorDocument.from_hash(
      "combined_units" => [ [ 1, 2 ] ],
      "teaching_starts_at" => "08:10",
      "teaching_ends_at" => "14:30"
    )
    assert_equal [], doc["combined_units"]
  end

  private

  def sign_in_as!(user, membership)
    issue = Auth::SessionManager.create_session!(user: user, membership: membership)
    cookies[Auth::SessionManager::COOKIE_NAME] = issue.raw_token
  end
end
