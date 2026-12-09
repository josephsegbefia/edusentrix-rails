# frozen_string_literal: true

require "test_helper"

class WorkspaceAcademicModalsTest < ActionDispatch::IntegrationTest
  setup do
    @graph = build_org_graph!
    @owner = create_user!(name: "Owner Modal", phone: "+233241000701", phone_verified_at: Time.current)
    @membership = create_membership!(
      user: @owner,
      organisation: @graph[:org_a],
      scope_type: "school",
      school: @graph[:school_a1],
      roles: %w[school_owner]
    )
    @school = @graph[:school_a1]
    @organisation = @graph[:org_a]
    issue = Auth::SessionManager.create_session!(user: @owner, membership: @membership)
    cookies[Auth::SessionManager::COOKIE_NAME] = issue.raw_token
  end

  test "academic years index embeds create dialog and empty illustration" do
    get workspace_academic_years_path
    assert_response :success
    assert_match(/create-academic-year-dialog/, response.body)
    assert_match(/academic_year_wizard/, response.body)
    assert_match(/No academic years yet/, response.body)
    assert_no_match(%r{marketing/illustrations}, response.body)
  end

  test "modal year wizard advances steps inside turbo frame" do
    post workspace_academic_years_path, params: {
      modal: "1",
      step: "details",
      academic_year: {
        name: "2027/2028",
        starts_on: "2027-09-01",
        ends_on: "2028-07-31"
      }
    }, headers: { "Turbo-Frame" => "academic_year_wizard" }

    assert_response :success
    assert_match(/Period structure|structure|Review|period/i, response.body)
    assert_match(/academic_year_wizard/, response.body)
  end

  test "classes index embeds bulk and add dialogs" do
    get workspace_class_sections_path
    assert_response :success
    assert_match(/bulk-classes-dialog/, response.body)
    assert_match(/add-class-dialog/, response.body)
    assert_match(/bulk_class_wizard/, response.body)
  end

  test "shared records seeder is disabled" do
    assert_raises(Demo::SharedRecordsSeeder::Disabled) do
      Demo::SharedRecordsSeeder.seed!
    end
  end
end
