# frozen_string_literal: true

require "test_helper"

class CommercialMarketplaceTest < ActionDispatch::IntegrationTest
  include PlatformFixtureHelper

  setup do
    @graph = build_org_graph!
    @owner = create_user!(name: "Billing Owner", phone: "+233241006001", phone_verified_at: Time.current)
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

  test "marketplace remains discovery focused without purchasable products" do
    get workspace_solutions_path
    assert_response :success
    get workspace_solution_path("timetable")
    assert_response :success
    assert_match(/Coming soon|Explore|Interest|Not yet implemented/i, response.body)
    assert_no_match(/Get quote/, response.body)

    get workspace_billing_invoices_path
    assert_response :success
    assert_match(/No subscription invoices yet/, response.body)
  end

  test "school administrator cannot access platform commercial admin" do
    admin = create_user!(name: "Admin", phone: "+233241006002", phone_verified_at: Time.current)
    membership = create_membership!(
      user: admin,
      organisation: @graph[:org_a],
      scope_type: "school",
      school: @graph[:school_a1],
      roles: %w[school_administrator]
    )
    issue = Auth::SessionManager.create_session!(user: admin, membership: membership)
    cookies[Auth::SessionManager::COOKIE_NAME] = issue.raw_token

    get platform_commercial_root_path
    assert_response :forbidden
  end
end
