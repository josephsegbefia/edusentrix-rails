# frozen_string_literal: true

require "test_helper"

class Workspace::SchoolWeekTest < ActionDispatch::IntegrationTest
  include PlatformFixtureHelper

  setup do
    @graph = build_org_graph!
    @school = @graph[:school_a1]
    @user = create_user!(name: "SW Admin", email: "sw-#{SecureRandom.hex(4)}@example.com")
    @membership = create_membership!(
      user: @user,
      organisation: @graph[:org_a],
      scope_type: "school",
      school: @school,
      roles: %w[school_administrator]
    )
    sign_in_as!(@user, @membership)
  end

  test "school week overview is reachable for free core admins without timetable entitlement" do
    get workspace_school_week_root_path
    assert_response :success
    assert_match(/School week/, response.body)
    assert_match(/New schedule/, response.body)
  end

  test "navigation includes School week under academic setup" do
    get workspace_path
    assert_response :success
    assert_match(/School week/, response.body)
    assert_match(%r{/workspace/school_week}, response.body)
  end

  test "setup create redirects to visual new schedule" do
    post workspace_school_week_setup_path
    assert_redirected_to new_workspace_school_week_schedule_path
  end

  test "questionnaire recovery path still validates inverted opens closes" do
    flow = Scheduling::AdaptiveFlow.new(school: @school, actor: @user)
    session = flow.resume_or_start!
    flow.answer!(session, question: "q.approach", value: "structured")
    session.reload
    flow.answer!(session, question: "q.operating_days", value: [ 1, 2, 3, 4, 5 ]) unless flow.skip?(session, "q.operating_days")
    session.reload
    flow.answer!(session, question: "q.group_weekdays", value: [ 1, 2, 3, 4 ]) unless flow.skip?(session, "q.group_weekdays")
    session.reload
    flow.answer!(session, question: "q.routine_name", value: "Primary — Regular school day") unless flow.skip?(session, "q.routine_name")
    session.reload
    session.update!(current_question: "q.opens_closes")

    patch workspace_school_week_setup_path, params: {
      question: "q.opens_closes",
      opens_at: "06:30",
      closes_at: "06:00",
      expected_updated_at: session.reload.updated_at.iso8601
    }
    assert_response :unprocessable_entity
    assert_match(/end time must be later|close after it opens/i, response.body)
    assert_equal "q.opens_closes", session.reload.current_question
  end

  test "overview offers resume unfinished draft without competing questionnaire CTA" do
    Scheduling::AdaptiveFlow.new(school: @school, actor: @user).resume_or_start!
    get workspace_school_week_root_path
    assert_response :success
    assert_match(/Resume unfinished draft/, response.body)
    assert_match(/Discard draft/, response.body)
    assert_match(/Start a new schedule|New schedule/, response.body)
    assert_match(/empty-school-week|empty-academic-years/, response.body)
    assert_no_match(/>Set up school week</, response.body)
    assert_no_match(/>Continue setup</, response.body)
    # One resume path in the empty state — not a duplicate banner + empty CTA pair
    assert_equal 1, response.body.scan(/Resume unfinished draft/).size
  end


  test "cross-tenant routine show is rejected" do
    other = @graph[:school_b1]
    routine = SchedulingRoutine.create!(
      organisation: other.organisation, school: other, name: "Foreign", status: "draft",
      approach: "structured", timezone: other.timezone, teaching_starts_at_local: "08:00", ordinary_lesson_minutes: 40
    )
    get workspace_school_week_routine_path(routine)
    assert_response :not_found
  end

  private

  def sign_in_as!(user, membership)
    issue = Auth::SessionManager.create_session!(user: user, membership: membership)
    cookies[Auth::SessionManager::COOKIE_NAME] = issue.raw_token
  end
end
