# frozen_string_literal: true

require "test_helper"

class WorkspaceBoundSessionDraftTest < ActionDispatch::IntegrationTest
  setup do
    @graph = build_org_graph!
    @owner = create_user!(name: "Owner Bound", phone: "+233241000811", phone_verified_at: Time.current)
    @membership_a1 = create_membership!(
      user: @owner,
      organisation: @graph[:org_a],
      scope_type: "school",
      school: @graph[:school_a1],
      roles: %w[school_owner]
    )
    @membership_a2 = create_membership!(
      user: @owner,
      organisation: @graph[:org_a],
      scope_type: "school",
      school: @graph[:school_a2],
      roles: %w[school_owner]
    )
    @school = @graph[:school_a1]
    @organisation = @graph[:org_a]
    sign_in!(@owner, @membership_a1)
  end

  def sign_in!(user, membership)
    issue = Auth::SessionManager.create_session!(user: user, membership: membership)
    cookies[Auth::SessionManager::COOKIE_NAME] = issue.raw_token
  end

  def advance_academic_year_wizard!
    post workspace_academic_years_path, params: {
      step: "details",
      academic_year: {
        name: "Bound Draft Year",
        starts_on: "2026-09-01",
        ends_on: "2027-07-31"
      }
    }
    assert_response :success

    post workspace_academic_years_path, params: {
      step: "structure",
      period_kind: "term",
      period_count: 2,
      regenerate_suggestions: "1"
    }
    assert_response :success
  end

  def advance_bulk_class_wizard!(year:, campus:, level:)
    post bulk_create_workspace_class_sections_path, params: {
      step: "basics",
      academic_year_id: year.id,
      campus_id: campus.id,
      naming: "letters"
    }
    assert_redirected_to bulk_workspace_class_sections_path(step: "levels")

    post bulk_create_workspace_class_sections_path, params: {
      step: "levels",
      levels: [ { education_level_id: level.id, stream_count: 1, selected: "1" } ]
    }
    assert_redirected_to bulk_workspace_class_sections_path(step: "review")
  end

  test "academic year draft cannot complete after switching school membership" do
    advance_academic_year_wizard!

    sign_in!(@owner, @membership_a2)

    assert_no_difference -> { AcademicYear.where(organisation_id: @organisation.id).count } do
      post workspace_academic_years_path, params: { step: "review", mark_active: "0" }
    end
    assert_redirected_to new_workspace_academic_year_path(step: "details")
    assert_match(/not valid for your current school context|expired|No draft/i, flash[:alert].to_s)
  end

  test "expired academic year draft is rejected" do
    advance_academic_year_wizard!

    travel 7.hours do
      assert_no_difference -> { AcademicYear.where(school_id: @school.id, name: "Bound Draft Year").count } do
        post workspace_academic_years_path, params: { step: "review", mark_active: "0" }
      end
      assert_redirected_to new_workspace_academic_year_path(step: "details")
      assert_match(/expired/i, flash[:alert].to_s)
    end
  end

  test "happy path academic year create still works" do
    advance_academic_year_wizard!

    assert_difference -> { AcademicYear.where(school_id: @school.id).count }, 1 do
      post workspace_academic_years_path, params: { step: "review", mark_active: "1" }
    end
    year = AcademicYear.find_by!(school_id: @school.id, name: "Bound Draft Year")
    assert_redirected_to workspace_academic_year_path(year)
    assert_operator year.academic_periods.count, :>=, 2
  end

  test "happy path bulk class create still works" do
    Institutions::EducationLevelConfigurator.new(school: @school).activate!(selected_keys: %w[p1])
    year = AcademicYear.create!(
      organisation: @organisation, school: @school, name: "Bound Bulk Year",
      starts_on: Date.new(2026, 9, 1), ends_on: Date.new(2027, 7, 31), status: "active"
    )
    campus = @school.campuses.active.first || Campus.create!(
      organisation: @organisation, school: @school, display_name: "Bound Main", status: "active"
    )
    level = @school.education_levels.find_by!(key: "p1")

    advance_bulk_class_wizard!(year: year, campus: campus, level: level)

    assert_difference -> { ClassSection.where(school_id: @school.id).count }, 1 do
      post bulk_create_workspace_class_sections_path, params: { step: "review" }
    end
    assert_redirected_to workspace_class_sections_path
    assert_match(/Created 1 class/, flash[:notice].to_s)
  end

  test "expired bulk class draft is rejected" do
    Institutions::EducationLevelConfigurator.new(school: @school).activate!(selected_keys: %w[p1])
    year = AcademicYear.create!(
      organisation: @organisation, school: @school, name: "Bound Bulk Expire",
      starts_on: Date.new(2026, 9, 1), ends_on: Date.new(2027, 7, 31), status: "active"
    )
    campus = @school.campuses.active.first || @graph[:campus_a1_main]
    level = @school.education_levels.find_by!(key: "p1")
    advance_bulk_class_wizard!(year: year, campus: campus, level: level)

    travel 7.hours do
      assert_no_difference -> { ClassSection.where(school_id: @school.id).count } do
        post bulk_create_workspace_class_sections_path, params: { step: "review" }
      end
      assert_redirected_to bulk_workspace_class_sections_path(step: "basics")
      assert_match(/expired/i, flash[:alert].to_s)
    end
  end

  test "student registration complete still works end to end" do
    Institutions::EducationLevelSeeder.seed_for_school!(@school)
    year = AcademicYear.create!(
      organisation: @organisation, school: @school, name: "Bound Reg Year",
      starts_on: Date.new(2026, 9, 1), ends_on: Date.new(2027, 7, 31), status: "active"
    )
    campus = @graph[:campus_a1_main]
    level = @school.education_levels.active.first
    section = ClassSection.create!(
      organisation: @organisation, school: @school, campus: campus, academic_year: year,
      education_level: level, name: "Bound Reg Class", status: "active"
    )

    patch register_workspace_students_path, params: {
      step: "personal",
      personal: { given_name: "Bound", family_name: "Registrant", student_identifier: "BOUND-REG-1" }
    }
    follow_redirect! if response.redirect?

    patch register_workspace_students_path, params: {
      step: "placement",
      placement: {
        campus_id: campus.id,
        academic_year_id: year.id,
        class_section_id: section.id,
        enrolled_on: Date.current
      }
    }
    follow_redirect! if response.redirect?

    patch register_workspace_students_path, params: { step: "guardians", guardians: { entries: [] } }
    follow_redirect! if response.redirect?

    patch register_workspace_students_path, params: { step: "additional", additional: { notes: "" } }
    follow_redirect! if response.redirect?

    assert_difference -> { Student.where(school_id: @school.id, student_identifier: "BOUND-REG-1").count }, 1 do
      post register_complete_workspace_students_path
    end
    student = Student.find_by!(school_id: @school.id, student_identifier: "BOUND-REG-1")
    assert_redirected_to workspace_student_path(student)
  end
end