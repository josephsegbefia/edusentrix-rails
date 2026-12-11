# frozen_string_literal: true

require "test_helper"

class WorkspaceInstitutionsDirectoryTest < ActionDispatch::IntegrationTest
  setup do
    @graph = build_org_graph!
    @graph[:org_a].update!(governance_mode: "educational_organisation")
    @owner = create_user!(name: "Owner Org", phone: "+233241000922", phone_verified_at: Time.current)
    @membership = create_membership!(
      user: @owner,
      organisation: @graph[:org_a],
      scope_type: "organisation",
      roles: %w[organisation_owner]
    )
    @school = @graph[:school_a1]
    @campus = Campus.create!(
      organisation: @graph[:org_a],
      school: @school,
      display_name: "Central Campus",
      location_label: "Kumasi",
      status: "active"
    )
    sign_in!(@owner, @membership)
  end

  def sign_in!(user, membership)
    issue = Auth::SessionManager.create_session!(user: user, membership: membership)
    cookies[Auth::SessionManager::COOKIE_NAME] = issue.raw_token
  end

  test "organisation profile renders hero and stats" do
    get workspace_organisation_path
    assert_response :success
    assert_match(/Institutional profile/i, response.body)
    assert_match(@graph[:org_a].display_name, response.body)
    assert_match(/Schools/, response.body)
    assert_match(/Campuses/, response.body)
    assert_match(/Update organisation/, response.body)
  end

  test "schools directory chrome and table view" do
    get workspace_schools_path(view: "cards")
    assert_response :success
    assert_match(/School Directory/i, response.body)
    assert_match(@school.display_name, response.body)
    assert_match(/Add school/, response.body)

    get workspace_schools_path(view: "table", tab: "active")
    assert_response :success
    assert_match(/es-directory-table/, response.body)
    assert_match(@school.display_name, response.body)
  end

  test "campuses directory chrome and filters" do
    get workspace_campuses_path(view: "cards")
    assert_response :success
    assert_match(/Campus Directory/i, response.body)
    assert_match(/Central Campus/, response.body)
    assert_match(/Add campus/, response.body)

    get workspace_campuses_path(view: "table", q: "Central")
    assert_response :success
    assert_match(/es-directory-table/, response.body)
    assert_match(/Central Campus/, response.body)
  end
end
