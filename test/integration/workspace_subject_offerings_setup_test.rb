# frozen_string_literal: true

require "test_helper"

class WorkspaceSubjectOfferingsSetupTest < ActionDispatch::IntegrationTest
  setup do
    @graph = build_org_graph!
    @owner = create_user!(name: "Owner Offerings", phone: "+233241000911", phone_verified_at: Time.current)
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
      organisation: @organisation, school: @school, name: "Offer UI Year",
      starts_on: Date.new(2026, 9, 1), ends_on: Date.new(2027, 7, 31), status: "active"
    )
    @level = @school.education_levels.active.first
    ClassSection.create!(
      organisation: @organisation, school: @school, campus: @campus, academic_year: @year,
      education_level: @level, name: "#{@level.name} A", status: "active"
    )
  end

  def sign_in!(user, membership)
    issue = Auth::SessionManager.create_session!(user: user, membership: membership)
    cookies[Auth::SessionManager::COOKIE_NAME] = issue.raw_token
  end

  test "subjects index includes offerings setup wizard" do
    get workspace_subjects_path
    assert_response :success
    assert_match(/Set up subject offerings/i, response.body)
    assert_match(/Grades covered/i, response.body)
    assert_match(/Assign to matching class groups/i, response.body)
    assert_match(/Create offerings/i, response.body)
    assert_match(/Mathematics/, response.body)
  end

  test "curriculum create builds subjects and offerings" do
    assert_difference -> { Subject.where(school_id: @school.id).count }, 2 do
      post curriculum_create_workspace_subjects_path, params: {
        academic_year_id: @year.id,
        education_level_ids: [ @level.id ],
        subject_names: %w[Mathematics English],
        assign_to_classes: "1"
      }
    end
    assert_redirected_to workspace_subjects_path
    assert_operator SubjectOffering.where(school_id: @school.id).count, :>=, 4
    assert SubjectOffering.exists?(school_id: @school.id, education_level_id: @level.id, class_section_id: nil)
    assert SubjectOffering.where(school_id: @school.id).where.not(class_section_id: nil).exists?
  end
end
