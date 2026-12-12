# frozen_string_literal: true

require "test_helper"

class Workspace::SchoolWeekDiscardDraftTest < ActionDispatch::IntegrationTest
  include PlatformFixtureHelper

  setup do
    @graph = build_org_graph!
    @school = @graph[:school_a1]
    @user = create_user!(name: "Discard Admin", email: "discard-#{SecureRandom.hex(4)}@example.com")
    @membership = create_membership!(
      user: @user,
      organisation: @graph[:org_a],
      scope_type: "school",
      school: @school,
      roles: %w[school_administrator]
    )
    sign_in_as!(@user, @membership)
    Institutions::EducationLevelSeeder.seed_for_school!(@school)
    @level = @school.education_levels.where(status: "active").order(:position).first
  end

  test "discard removes questionnaire draft and clears resume CTA" do
    Scheduling::AdaptiveFlow.new(school: @school, actor: @user).resume_or_start!
    get workspace_school_week_root_path
    assert_match(/Resume unfinished draft/, response.body)
    assert_match(/Discard draft/, response.body)

    post workspace_school_week_discard_draft_path
    assert_redirected_to workspace_school_week_root_path
    follow_redirect!
    assert_response :success
    assert_no_match(/Resume unfinished draft/, response.body)
    assert_match(/New schedule/, response.body)
    assert_equal 0, SchedulingSetupSession.open_for(@school, @user).count
  end

  test "discard removes draft routine via actions menu endpoint" do
    routine = Scheduling::RoutineFactory.new(school: @school, actor: @user).create_draft!(
      Scheduling::EditorDocument.blank(
        "name" => "Discardable",
        "education_level_ids" => [ @level.id ],
        "weekdays" => [ 1, 2, 3 ],
        "teaching_starts_at" => "08:00",
        "teaching_ends_at" => "13:00",
        "ordinary_lesson_minutes" => 35
      )
    )

    post discard_workspace_school_week_routine_path(routine)
    assert_redirected_to workspace_school_week_root_path
    assert_not SchedulingRoutine.exists?(routine.id)

    get workspace_school_week_root_path
    assert_response :success
    assert_no_match(/Discardable/, response.body)
    assert_match(/New schedule|Build your school day/, response.body)
  end

  test "visiting school week does not create a draft automatically" do
    assert_difference -> { SchedulingSetupSession.count }, 0 do
      assert_difference -> { SchedulingRoutine.count }, 0 do
        get workspace_school_week_root_path
        assert_response :success
      end
    end
  end

  private

  def sign_in_as!(user, membership)
    issue = Auth::SessionManager.create_session!(user: user, membership: membership)
    cookies[Auth::SessionManager::COOKIE_NAME] = issue.raw_token
  end
end
