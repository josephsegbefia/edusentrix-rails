# frozen_string_literal: true

require "test_helper"

class WorkspaceSidebarTest < ActionDispatch::IntegrationTest
  setup do
    @graph = build_org_graph!
    @owner = create_user!(name: "Sidebar Owner", phone: "+233200099801", phone_verified_at: Time.current)
    @membership = create_membership!(user: @owner, organisation: @graph[:org_a], school: @graph[:school_a1], scope_type: "school", roles: %w[school_owner])
    issue = Auth::SessionManager.create_session!(user: @owner, membership: @membership)
    cookies[Auth::SessionManager::COOKIE_NAME] = issue.raw_token
  end

  test "desktop and mobile share destinations and active states with a closed mobile dialog" do
    get workspace_path
    assert_response :success
    desktop = css_select(".es-app-sidebar .es-app-nav__link").map { |link| link["href"] }
    mobile = css_select("#workspace-mobile-nav .es-app-nav__link").map { |link| link["href"] }
    assert_equal desktop, mobile
    assert_select '.es-app-nav__link[aria-current="page"][aria-label="Home"]', count: 2
    assert_select '#workspace-mobile-nav[hidden][inert][role="dialog"]'
    assert_select '.es-app-sidebar [data-section="access"] a', count: 2
  end

  test "campus navigation stays active when its link includes a school query" do
    get workspace_campuses_path(school_id: @graph[:school_a1].id)
    assert_response :success
    assert_select '.es-app-nav__link[aria-current="page"][aria-label="Campuses"]', count: 2
  end

  test "school profile remains active while editing" do
    get edit_workspace_school_path(@graph[:school_a1])
    assert_redirected_to workspace_school_path(@graph[:school_a1], edit: 1)
    follow_redirect!
    assert_response :success
    assert_select '.es-app-nav__link[aria-current="page"][aria-label="School profile"]', count: 2
  end

  test "notification badges show the actual unread count in both navigation surfaces" do
    Notification.create!(recipient: @owner, organisation: @graph[:org_a], school: @graph[:school_a1], category: "system", title: "Ready", body: "A test update")
    get workspace_path
    assert_response :success
    assert_select '.es-app-nav__link[aria-label="Notifications"] .es-app-nav__badge', text: "1", count: 2
    assert_select '.es-app-nav__link[aria-label="Task centre"] .es-app-nav__badge', count: 0
  end

  test "academic period pages keep their parent academic years destination active" do
    year = AcademicYear.create!(organisation: @graph[:org_a], school: @graph[:school_a1], name: "2026/2027", starts_on: Date.new(2026, 9, 1), ends_on: Date.new(2027, 7, 31))
    get new_workspace_academic_year_academic_period_path(year)
    assert_response :success
    assert_select '.es-app-nav__link[aria-current="page"][aria-label="Academic years"]', count: 2
    assert_select '[data-group="academic"][aria-expanded="true"]', count: 2
  end

  test "organisation workspace uses its own identity and eligible membership switch" do
    @graph[:org_a].update!(governance_mode: "educational_organisation")
    membership = create_membership!(user: @owner, organisation: @graph[:org_a], scope_type: "organisation", roles: %w[organisation_owner])
    issue = Auth::SessionManager.create_session!(user: @owner, membership: membership)
    cookies[Auth::SessionManager::COOKIE_NAME] = issue.raw_token
    get workspace_path
    assert_response :success
    assert_select ".es-app-sidebar .es-app-school[href=?]", institutional_context_path do
      assert_select ".es-app-school__name", text: @graph[:org_a].display_name
    end
    assert_select '.es-app-sidebar [aria-label="Organisation"]', count: 1
    assert_select '.es-app-sidebar [aria-label="Students"]', count: 0
  end
end
