# frozen_string_literal: true

require "test_helper"

class WorkspaceContextNavigationTest < ActionDispatch::IntegrationTest
  setup do
    @graph = build_org_graph!
    @owner = create_user!(name: "Context Owner", phone: "+233200099811", phone_verified_at: Time.current)
    @membership = create_membership!(user: @owner, organisation: @graph[:org_a], school: @graph[:school_a1], scope_type: "school", roles: %w[school_owner])
    SolutionEntitlement.create!(organisation: @graph[:org_a], school: @graph[:school_a1], solution_key: "finance", status: "active", source: "test")
    issue = Auth::SessionManager.create_session!(user: @owner, membership: @membership)
    cookies[Auth::SessionManager::COOKIE_NAME] = issue.raw_token
  end

  test "core sidebar exposes switcher and keeps finance out of ordinary core links" do
    get workspace_path
    assert_response :success
    assert_select ".es-app-workspace__trigger .es-app-workspace__name", text: "Core"
    assert_select ".es-app-workspace__option-label", text: "Finance"
    assert_select '.es-app-nav__link[aria-label="Finance"]', count: 0
    assert_select '.es-app-nav__link[aria-label="Solutions"]', count: 2
    assert_select '.es-app-nav__link[aria-label="Billing"]', count: 2
  end

  test "finance deep link restores finance workspace navigation" do
    get workspace_finance_root_path
    assert_response :success
    assert_select ".es-app-workspace__trigger .es-app-workspace__name", text: "Finance"
    assert_select '.es-app-nav__link[aria-label="Overview"][aria-current="page"]', count: 2
    assert_select '.es-app-nav__link[aria-label="Core workspace"]', count: 2
    assert_select '.es-app-nav__link[aria-label="Students"]', count: 0
    assert_select ".es-finance-nav", count: 0
  end

  test "returning to core restores core navigation" do
    get workspace_finance_root_path
    assert_response :success
    get workspace_path
    assert_response :success
    assert_select ".es-app-workspace__trigger .es-app-workspace__name", text: "Core"
    assert_select '.es-app-nav__link[aria-label="Home"][aria-current="page"]', count: 2
    assert_select '.es-app-nav__link[aria-label="Overview"]', count: 0
  end

  test "unauthorized finance context redirects to core" do
    SolutionEntitlement.where(school: @graph[:school_a1], solution_key: "finance").update_all(status: "expired", ends_at: 1.hour.ago, updated_at: Time.current)
    get workspace_finance_root_path
    assert_redirected_to workspace_path
  end
end
