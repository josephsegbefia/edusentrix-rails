# frozen_string_literal: true

require "test_helper"

class WorkspaceSubjectsDirectoryTest < ActionDispatch::IntegrationTest
  setup do
    @graph = build_org_graph!
    @owner = create_user!(name: "Owner Subjects", phone: "+233241000901", phone_verified_at: Time.current)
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
    Institutions::EducationLevelSeeder.seed_for_school!(@school)

    @subject = Subject.create!(
      organisation: @organisation, school: @school, name: "Creative Arts", code: "CARTS", status: "active"
    )
  end

  def sign_in!(user, membership)
    issue = Auth::SessionManager.create_session!(user: user, membership: membership)
    cookies[Auth::SessionManager::COOKIE_NAME] = issue.raw_token
  end

  test "subjects index renders directory chrome and cards" do
    get workspace_subjects_path(view: "cards")
    assert_response :success
    assert_match(/Subject Directory/i, response.body)
    assert_match(/Total Subjects/, response.body)
    assert_match(/Creative Arts/, response.body)
    assert_match(/Set up offerings/, response.body)
    assert_match(/Add subject/, response.body)
    assert_match(/Export/, response.body)
    assert_select "label", text: "Grade band"
  end

  test "table view and search work" do
    get workspace_subjects_path(view: "table", q: "Creative")
    assert_response :success
    assert_match(/es-directory-table/, response.body)
    assert_match(/Creative Arts/, response.body)
  end

  test "export downloads csv" do
    get export_workspace_subjects_path
    assert_response :success
    assert_equal "text/csv", response.media_type
    assert_includes response.body, "Creative Arts"
  end

  test "export requires exports.run" do
    PermissionOverride.create!(membership: @membership, permission_key: "exports.run", effect: "revoke")

    get export_workspace_subjects_path
    assert_redirected_to workspace_path
  end
end
