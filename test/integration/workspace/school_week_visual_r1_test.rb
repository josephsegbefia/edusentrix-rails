# frozen_string_literal: true

require "test_helper"

class Workspace::SchoolWeekVisualR1Test < ActionDispatch::IntegrationTest
  include PlatformFixtureHelper

  setup do
    @graph = build_org_graph!
    @school = @graph[:school_a1]
    @user = create_user!(name: "SW R1 Admin", email: "sw-r1-#{SecureRandom.hex(4)}@example.com")
    @membership = create_membership!(
      user: @user,
      organisation: @graph[:org_a],
      scope_type: "school",
      school: @school,
      roles: %w[school_administrator]
    )
    sign_in_as!(@user, @membership)
    Institutions::EducationLevelSeeder.seed_for_school!(@school)
    @level = @school.education_levels.where(status: "active").order(:position, :name).first
  end

  test "overview primary CTA is New schedule not questionnaire" do
    get workspace_school_week_root_path
    assert_response :success
    assert_match(/New schedule/, response.body)
    assert_no_match(/>Set up school week</, response.body)
  end

  test "quick create opens draft editor" do
    skip "No education level seeded" unless @level

    post workspace_school_week_schedules_path, params: {
      schedule: {
        name: "Primary 1–6 Regular",
        approach: "structured",
        all_levels: "false",
        education_level_ids: [ @level.id ],
        weekdays: [ 1, 2, 3, 4, 5 ],
        teaching_starts_at: "08:00",
        teaching_ends_at: "14:30",
        ordinary_lesson_minutes: 40,
        transition_minutes: 5
      }
    }
    assert_response :redirect
    routine = SchedulingRoutine.for_school(@school).order(created_at: :desc).first
    assert_equal "draft", routine.status
    assert_redirected_to edit_workspace_school_week_routine_path(routine)
    follow_redirect!
    assert_response :success
    assert_match(/Save schedule/, response.body)
    assert_match(/Add activity/, response.body)
  end

  test "weekly views show one draft per day when multiple education levels share it" do
    level_ids = @school.education_levels.where(status: "active").order(:position, :name).first(2).map(&:id)
    assert_equal 2, level_ids.size
    routine = Scheduling::RoutineFactory.new(school: @school, actor: @user).create_draft!(
      Scheduling::EditorDocument.blank(
        "name" => "Shared primary schedule", "education_level_ids" => level_ids,
        "opens_at" => "08:00", "closes_at" => "14:30"
      )
    )

    get workspace_school_week_root_path(routine_id: routine.id, tab: "weekly")
    assert_response :success
    assert_select ".es-week-schedule__chip", count: 5
    assert_select ".es-week-schedule__status", text: "Draft", count: 5

    get edit_workspace_school_week_routine_path(routine, tab: "weekly")
    assert_response :success
    assert_select ".es-week-schedule__chip", count: 5
    assert_select ".es-week-schedule__head > :first-child", text: "Mon"
  end

  test "preview endpoint rejects inverted window without 500" do
    skip "No education level seeded" unless @level
    post workspace_school_week_schedules_path, params: {
      schedule: {
        name: "Preview day",
        approach: "structured",
        all_levels: "true",
        weekdays: [ 1, 2, 3, 4, 5 ],
        teaching_starts_at: "08:00",
        teaching_ends_at: "14:00",
        ordinary_lesson_minutes: 40
      }
    }
    routine = SchedulingRoutine.for_school(@school).order(created_at: :desc).first

    post preview_workspace_school_week_routine_path(routine), params: {
      schedule: {
        name: "Preview day",
        approach: "structured",
        all_levels: "true",
        weekdays: [ 1 ],
        teaching_starts_at: "06:30",
        teaching_ends_at: "06:00",
        ordinary_lesson_minutes: 40
      },
      sequence: 1
    }
    assert_response :success
    assert_match(/end time must be later|must end after|close after it opens|Lessons must close/i, response.body)
  end

  test "setup create demotes to visual new schedule" do
    post workspace_school_week_setup_path
    assert_redirected_to new_workspace_school_week_schedule_path
  end

  test "resume unfinished draft converts into editor" do
    session = SchedulingSetupSession.create!(
      organisation: @school.organisation,
      school: @school,
      actor: @user,
      status: "in_progress",
      current_question: "q.opens_closes",
      answers: {
        "q.approach" => { "value" => "structured" },
        "q.routine_name" => { "value" => "Recovered day" },
        "q.operating_days" => { "value" => [ 1, 2, 3, 4, 5 ] },
        "q.group_weekdays" => { "value" => [ 1, 2, 3, 4, 5 ] },
        "q.scope" => { "value" => { "all_levels" => true, "education_level_ids" => [] } },
        "q.opens_closes" => { "value" => { "opens_at" => "06:30", "closes_at" => "06:00" } },
        "q.teaching_bounds" => { "value" => { "teaching_starts_at" => "08:00", "teaching_ends_at" => "14:30" } },
        "q.ordinary_duration" => { "value" => 40 }
      },
      metadata: {}
    )

    post workspace_school_week_resume_draft_path
    assert_response :redirect
    routine = SchedulingRoutine.for_school(@school).find_by(name: "Recovered day")
    assert routine.present?
    assert_equal "draft", routine.status
    assert_equal "completed", session.reload.status
    follow_redirect!
    assert_response :success
  end

  test "hub shows schedule cards after create" do
    skip "No education level seeded" unless @level
    routine = Scheduling::RoutineFactory.new(school: @school, actor: @user).create_draft!(
      Scheduling::EditorDocument.blank(
        "name" => "Hub card day",
        "education_level_ids" => [ @level.id ],
        "weekdays" => [ 1, 2, 3, 4 ],
        "teaching_starts_at" => "08:00",
        "teaching_ends_at" => "13:00",
        "ordinary_lesson_minutes" => 35
      )
    )
    get workspace_school_week_root_path(routine_id: routine.id)
    assert_response :success
    assert_match(/Hub card day/, response.body)
    assert_match(/Daily schedule/, response.body)
    assert_match(/Weekly view/, response.body)
  end

  private

  def sign_in_as!(user, membership)
    issue = Auth::SessionManager.create_session!(user: user, membership: membership)
    cookies[Auth::SessionManager::COOKIE_NAME] = issue.raw_token
  end
end
