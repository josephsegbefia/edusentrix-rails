# frozen_string_literal: true

require "test_helper"

class WorkspaceTeamSolutionsTasksDirectoryTest < ActionDispatch::IntegrationTest
  setup do
    @graph = build_org_graph!
    @owner = create_user!(name: "Owner Triple", phone: "+233241000931", phone_verified_at: Time.current, email: "owner.triple@test.app", email_verified_at: Time.current)
    @membership = create_membership!(
      user: @owner,
      organisation: @graph[:org_a],
      scope_type: "school",
      school: @graph[:school_a1],
      roles: %w[school_owner]
    )
    @school = @graph[:school_a1]
    @organisation = @graph[:org_a]
    sign_in!(@owner, @membership)
  end

  def sign_in!(user, membership)
    issue = Auth::SessionManager.create_session!(user: user, membership: membership)
    cookies[Auth::SessionManager::COOKIE_NAME] = issue.raw_token
  end

  test "team directory renders membership chrome" do
    get workspace_team_path(view: "cards")
    assert_response :success
    assert_match(/Member Directory/i, response.body)
    assert_match(/Total Members/, response.body)
    assert_match(/Owner Triple/, response.body)
    assert_match(/Invite teammate|All invitations|Active/i, response.body)
  end

  test "solutions directory renders catalogue chrome" do
    get workspace_solutions_path(view: "cards")
    assert_response :success
    assert_match(/Solutions Directory/i, response.body)
    assert_match(/Catalogue/, response.body)
    assert_match(/Timetable/, response.body)
    assert_match(/Interests saved/, response.body)
  end

  test "tasks directory renders actor-scoped chrome" do
    BackgroundTask.create!(
      organisation: @organisation,
      school: @school,
      actor: @owner,
      task_type: "demo.deterministic",
      status: "queued",
      queue_name: "default",
      queued_at: Time.current
    )

    get workspace_tasks_path(view: "cards")
    assert_response :success
    assert_match(/Task Directory/i, response.body)
    assert_match(/Your tasks/, response.body)
    assert_match(/demo.deterministic/, response.body)
    assert_match(/Open/, response.body)
  end

  test "solutions search and interested tab work" do
    @school.update!(solution_interests: %w[finance])
    get workspace_solutions_path(tab: "interested")
    assert_response :success
    assert_match(/Finance/, response.body)
    refute_match(/>\s*Timetable\s*</, response.body)

    get workspace_solutions_path(q: "fee")
    assert_response :success
    assert_match(/Finance/, response.body)
  end
end
