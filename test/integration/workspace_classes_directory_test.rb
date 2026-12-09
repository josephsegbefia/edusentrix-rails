# frozen_string_literal: true

require "test_helper"

class WorkspaceClassesDirectoryTest < ActionDispatch::IntegrationTest
  setup do
    @graph = build_org_graph!
    @owner = create_user!(name: "Owner Classes", phone: "+233241000801", phone_verified_at: Time.current)
    @membership = create_membership!(
      user: @owner,
      organisation: @graph[:org_a],
      scope_type: "school",
      school: @graph[:school_a1],
      roles: %w[school_owner]
    )
    @school = @graph[:school_a1]
    @organisation = @graph[:org_a]
    @campus = @graph[:campus_a1_main]
    sign_in!(@owner, @membership)
    Institutions::EducationLevelSeeder.seed_for_school!(@school)

    @year = AcademicYear.create!(
      organisation: @organisation, school: @school, name: "Classes UI Year",
      starts_on: Date.new(2026, 9, 1), ends_on: Date.new(2027, 7, 31), status: "active"
    )
    @level = @school.education_levels.active.first
    @section = ClassSection.create!(
      organisation: @organisation, school: @school, campus: @campus, academic_year: @year,
      education_level: @level, name: "JHS 1A", status: "active"
    )
  end

  def sign_in!(user, membership)
    issue = Auth::SessionManager.create_session!(user: user, membership: membership)
    cookies[Auth::SessionManager::COOKIE_NAME] = issue.raw_token
  end

  test "classes index renders directory chrome and cards" do
    get workspace_class_sections_path(view: "cards")
    assert_response :success
    assert_match(/Class Directory/i, response.body)
    assert_match(/Total Classes/, response.body)
    assert_match(/JHS 1A/, response.body)
    assert_match(/Bulk create/, response.body)
    assert_match(/Add class/, response.body)
    assert_match(/Export/, response.body)
    assert_match(/All stages/, response.body)
  end

  test "table view and search work" do
    get workspace_class_sections_path(view: "table", q: "JHS")
    assert_response :success
    assert_match(/es-directory-table/, response.body)
    assert_match(/JHS 1A/, response.body)
  end

  test "export downloads csv" do
    get export_workspace_class_sections_path(view: "cards")
    assert_response :success
    assert_equal "text/csv", response.media_type
    assert_includes response.body, "JHS 1A"
  end
end
