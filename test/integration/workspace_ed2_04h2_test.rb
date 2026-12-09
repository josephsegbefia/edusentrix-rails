# frozen_string_literal: true

require "test_helper"

class WorkspaceEd204h2Test < ActionDispatch::IntegrationTest
  setup do
    @graph = build_org_graph!
    @owner = create_user!(name: "Owner H2", phone: "+233241000601", phone_verified_at: Time.current)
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

  test "education levels require explicit confirmation and do not auto-seed on index" do
    get workspace_education_levels_path
    assert_response :success
    assert_equal 0, EducationLevel.where(school_id: @school.id).count

    post configure_workspace_education_levels_path, params: { level_keys: %w[kg1 p1] }
    assert_redirected_to workspace_education_levels_path
    assert_equal 2, EducationLevel.where(school_id: @school.id, status: "active").count
    assert_equal [ "KG 1", "Primary 1" ].sort, EducationLevel.where(school_id: @school.id).pluck(:name).sort
  end

  test "bulk class create is transactional and skips duplicates" do
    Institutions::EducationLevelConfigurator.new(school: @school).activate!(selected_keys: %w[p1])
    year = AcademicYear.create!(
      organisation: @organisation, school: @school, name: "H2 Year",
      starts_on: Date.new(2026, 9, 1), ends_on: Date.new(2027, 7, 31), status: "active"
    )
    campus = @school.campuses.active.first || Campus.create!(
      organisation: @organisation, school: @school, display_name: "Main H2", status: "active"
    )
    level = @school.education_levels.find_by!(key: "p1")

    post bulk_create_workspace_class_sections_path, params: {
      step: "basics", academic_year_id: year.id, campus_id: campus.id, naming: "letters"
    }
    assert_redirected_to bulk_workspace_class_sections_path(step: "levels")

    post bulk_create_workspace_class_sections_path, params: {
      step: "levels",
      levels: [ { education_level_id: level.id, stream_count: 2, selected: "1" } ]
    }
    assert_redirected_to bulk_workspace_class_sections_path(step: "review")

    assert_difference -> { ClassSection.where(school_id: @school.id).count }, 2 do
      post bulk_create_workspace_class_sections_path, params: { step: "review" }
    end

    assert_no_difference -> { ClassSection.where(school_id: @school.id).count } do
      # Rebuild draft path for second attempt with same names
      post bulk_create_workspace_class_sections_path, params: {
        step: "basics", academic_year_id: year.id, campus_id: campus.id, naming: "letters"
      }
      post bulk_create_workspace_class_sections_path, params: {
        step: "levels",
        levels: [ { education_level_id: level.id, stream_count: 2, selected: "1" } ]
      }
      post bulk_create_workspace_class_sections_path, params: { step: "review" }
    end
  end

  test "curriculum subject setup creates selected templates and offerings" do
    Institutions::EducationLevelConfigurator.new(school: @school).activate!(selected_keys: %w[p1])
    year = AcademicYear.create!(
      organisation: @organisation, school: @school, name: "H2 Subjects Year",
      starts_on: Date.new(2026, 9, 1), ends_on: Date.new(2027, 7, 31), status: "active"
    )
    level = @school.education_levels.find_by!(key: "p1")

    post curriculum_create_workspace_subjects_path, params: {
      academic_year_id: year.id,
      education_level_ids: [ level.id ],
      subject_names: [ "Mathematics", "English" ],
      custom_subjects: [ { name: "Robotics Club", code: "ROBOCLUB" } ],
      assign_to_classes: "0"
    }
    assert_redirected_to workspace_subjects_path
    names = Subject.where(school_id: @school.id).pluck(:name)
    assert_includes names, "Mathematics"
    assert_includes names, "English"
    assert_includes names, "Robotics Club"
    assert_equal 3, names.size
    assert_operator SubjectOffering.where(school_id: @school.id, education_level_id: level.id).count, :>=, 3
  end

  test "empty academic years page renders premium empty state without fabricated records" do
    get workspace_academic_years_path
    assert_response :success
    assert_match(/No academic years yet/, response.body)
    assert_equal 0, AcademicYear.where(school_id: @school.id).count
  end
end
