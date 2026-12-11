# frozen_string_literal: true

require "test_helper"

class WorkspaceEd204Test < ActionDispatch::IntegrationTest
  setup do
    @graph = build_org_graph!
    @owner = create_user!(name: "Owner Ada", phone: "+233241000401", phone_verified_at: Time.current)
    @membership = create_membership!(
      user: @owner,
      organisation: @graph[:org_a],
      scope_type: "school",
      school: @graph[:school_a1],
      roles: %w[school_owner]
    )
    issue = Auth::SessionManager.create_session!(user: @owner, membership: @membership)
    cookies[Auth::SessionManager::COOKIE_NAME] = issue.raw_token
  end

  def sign_in!(user, membership)
    issue = Auth::SessionManager.create_session!(user: user, membership: membership)
    cookies[Auth::SessionManager::COOKIE_NAME] = issue.raw_token
  end

  test "owner dashboard and shell show institutional navigation" do
    get workspace_path
    assert_response :success
    assert_match(/Hello, Owner/i, response.body)
    assert_match(/School owner/i, response.body)
    assert_match(/Team &amp; permissions|Team & permissions/, response.body)
    assert_match(/Solutions/, response.body)
    assert_select ".es-app-shell"
  end

  test "core-only school browses catalogue without purchase labels for planned solutions" do
    get workspace_solutions_path
    assert_response :success
    assert_match(/Timetable/, response.body)
    assert_match(/Planned/, response.body)
    assert_no_match(/Buy now|Subscribe|Free plan|\$\d/i, response.body)
  end

  test "sibling school access is rejected" do
    get workspace_school_path(@graph[:school_a2])
    assert_redirected_to workspace_schools_path
  end

  test "cross-organisation school access is rejected" do
    get workspace_school_path(@graph[:school_b1])
    assert_redirected_to workspace_schools_path
  end

  test "campus create within authorized school" do
    assert_difference -> { Campus.where(school_id: @graph[:school_a1].id).count }, 1 do
      post workspace_campuses_path, params: {
        campus: {
          school_id: @graph[:school_a1].id,
          display_name: "West Campus",
          location_label: "Kasoa"
        }
      }
    end
    assert_response :redirect
  end

  test "unauthorized teacher cannot manage campuses" do
    teacher = create_user!(name: "Teacher", phone: "+233241000402", phone_verified_at: Time.current)
    tm = create_membership!(
      user: teacher,
      organisation: @graph[:org_a],
      scope_type: "school",
      school: @graph[:school_a1],
      roles: %w[teacher]
    )
    sign_in!(teacher, tm)
    get workspace_campuses_path
    assert_redirected_to workspace_path
  end

  test "entitlement expired blocks finance permission while core remains" do
    entitle!(organisation: @graph[:org_a], school: @graph[:school_a1], solution_key: "finance").update!(status: "expired")
    gate = Authorization::Gate.new(
      actor: @owner,
      membership: @membership,
      organisation: @graph[:org_a],
      school: @graph[:school_a1]
    )
    assert gate.allow?("school.settings.manage")
    refute gate.allow?("finance.reports.read")
  end

  test "interest toggle does not create entitlements" do
    assert_no_difference -> { SolutionEntitlement.count } do
      post toggle_interest_workspace_solution_path("timetable")
    end
    assert_includes @graph[:school_a1].reload.solution_interests, "timetable"
  end

  test "suspended membership cannot open workspace" do
    @membership.suspend!
    get workspace_path
    assert_response :redirect
  end

  test "notifications mark read" do
    note = Notification.create!(
      recipient: @owner,
      organisation: @graph[:org_a],
      school: @graph[:school_a1],
      category: "system",
      title: "Hello",
      body: "Workspace ready"
    )
    post mark_read_workspace_notification_path(note)
    assert_redirected_to workspace_notifications_path
    assert note.reload.read?
  end

  test "timetable-only entitlement does not enable finance permissions" do
    entitle!(organisation: @graph[:org_a], school: @graph[:school_a1], solution_key: "timetable")
    gate = Authorization::Gate.new(
      actor: @owner,
      membership: @membership,
      organisation: @graph[:org_a],
      school: @graph[:school_a1]
    )
    assert Entitlements::Gate.enabled?("timetable", organisation: @graph[:org_a], school: @graph[:school_a1])
    refute gate.allow?("finance.invoices.manage")
  end

  test "navigation registry hides unavailable solution modules" do
    registry = Navigation::Registry.new(
      gate: Authorization::Gate.new(
        actor: @owner,
        membership: @membership,
        organisation: @graph[:org_a],
        school: @graph[:school_a1]
      ),
      helpers: Rails.application.routes.url_helpers,
      membership: @membership,
      organisation: @graph[:org_a],
      school: @graph[:school_a1]
    )
    keys = registry.items.map(&:key)
    assert_includes keys, "dashboard"
    assert_includes keys, "solutions"
    refute_includes keys, "timetable_module"
  end
end
