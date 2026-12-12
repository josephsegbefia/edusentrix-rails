# frozen_string_literal: true

require "test_helper"

# ED2-07B+ RESET — verify School Day is absent from active application surface.
class Workspace::SchoolDayRemovalTest < ActionDispatch::IntegrationTest
  include PlatformFixtureHelper

  setup do
    @graph = build_org_graph!
    @school = @graph[:school_a1]
    @owner = create_user!(name: "Owner SD Reset", email: "owner-sd-reset@example.com", phone: "+233200000901")
    @membership = create_membership!(
      user: @owner,
      organisation: @graph[:org_a],
      scope_type: "school",
      school: @school,
      roles: %w[school_owner]
    )
    entitle!(organisation: @graph[:org_a], school: @school, solution_key: "timetable")
    sign_in_as!(@owner, @membership)
  end

  test "legacy school day routes are unavailable" do
    get "/workspace/school_day/structures"
    assert_response :not_found

    get "/workspace/school_day/guided_sessions/new"
    assert_response :not_found
  end

  test "navigation and timetable overview omit school day discovery" do
    get workspace_path
    assert_response :success
    assert_no_match(/School day/i, response.body)
    assert_no_match(%r{/workspace/school_day}, response.body)

    get workspace_timetable_root_path
    assert_response :success
    assert_no_match(%r{/workspace/school_day}, response.body)
    assert_match(/School week/i, response.body)
  end

  test "school day permissions are absent from catalogue" do
    keys = Authorization::PermissionCatalogue::CATALOGUE.map(&:key)
    assert keys.none? { |key| key.start_with?("school_day.") }
    assert Capabilities::Matrix::ENTRIES.none? { |entry| entry.key.start_with?("core.school_day.") }
  end

  private

  def sign_in_as!(user, membership)
    issue = Auth::SessionManager.create_session!(user: user, membership: membership)
    cookies[Auth::SessionManager::COOKIE_NAME] = issue.raw_token
  end
end
