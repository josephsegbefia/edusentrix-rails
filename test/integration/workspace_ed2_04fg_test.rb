# frozen_string_literal: true

require "test_helper"

class WorkspaceEd204fgTest < ActionDispatch::IntegrationTest
  setup do
    @graph = build_org_graph!
    @owner = create_user!(name: "Owner FG", phone: "+233241000501", phone_verified_at: Time.current)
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
  end

  def sign_in!(user, membership)
    issue = Auth::SessionManager.create_session!(user: user, membership: membership)
    cookies[Auth::SessionManager::COOKIE_NAME] = issue.raw_token
  end

  test "school owner can create academic year with pack periods" do
    post workspace_academic_years_path, params: {
      step: "details",
      academic_year: {
        name: "2026/2027 FG",
        starts_on: "2026-09-01",
        ends_on: "2027-07-31"
      }
    }
    assert_response :success
    assert_match(/period|structure|Term/i, response.body)

    post workspace_academic_years_path, params: {
      step: "structure",
      period_kind: "term",
      period_count: 3,
      regenerate_suggestions: "1"
    }
    assert_response :success
    assert_match(/Review academic year|Proposed periods/i, response.body)

    assert_difference -> { AcademicYear.where(school_id: @school.id).count }, 1 do
      post workspace_academic_years_path, params: { step: "review", mark_active: "1" }
    end
    year = AcademicYear.find_by!(school_id: @school.id, name: "2026/2027 FG")
    assert_redirected_to workspace_academic_year_path(year)
    assert_operator year.academic_periods.count, :>=, 3
  end

  test "class and subject creation stay school scoped" do
    year = AcademicYear.create!(
      organisation: @organisation, school: @school, name: "FG Year",
      starts_on: Date.new(2026, 9, 1), ends_on: Date.new(2027, 7, 31), status: "active"
    )
    level = @school.education_levels.active.first
    campus = @school.campuses.active.first || Campus.create!(
      organisation: @organisation, school: @school, display_name: "Main FG", status: "active"
    )

    post workspace_class_sections_path, params: {
      class_section: {
        name: "JHS 1A FG",
        campus_id: campus.id,
        academic_year_id: year.id,
        education_level_id: level.id,
        status: "active"
      }
    }
    section = ClassSection.find_by!(school_id: @school.id, name: "JHS 1A FG")
    assert_redirected_to workspace_class_section_path(section)

    post workspace_subjects_path, params: { subject: { name: "Mathematics FG", code: "MATH", status: "active" } }
    subject = Subject.find_by!(school_id: @school.id, name: "Mathematics FG")
    assert_redirected_to workspace_subject_path(subject)
  end

  test "student registration creates enrolment without login identity" do
    year = AcademicYear.create!(
      organisation: @organisation, school: @school, name: "FG Enrol Year",
      starts_on: Date.new(2026, 9, 1), ends_on: Date.new(2027, 7, 31), status: "active"
    )
    campus = @school.campuses.active.first || Campus.create!(
      organisation: @organisation, school: @school, display_name: "Main FG", status: "active"
    )
    level = @school.education_levels.active.first
    section = ClassSection.create!(
      organisation: @organisation, school: @school, campus: campus, academic_year: year,
      education_level: level, name: "P1A FG", status: "active"
    )

    get register_workspace_students_path
    assert_response :success

    patch register_workspace_students_path, params: {
      step: "personal",
      personal: { given_name: "Ama", family_name: "Mensah", student_identifier: "STU-FG-1" }
    }
    assert_response :redirect

    patch register_workspace_students_path, params: {
      step: "placement",
      placement: {
        campus_id: campus.id,
        academic_year_id: year.id,
        class_section_id: section.id,
        enrolled_on: Date.current
      }
    }
    assert_response :redirect

    patch register_workspace_students_path, params: {
      step: "guardians",
      guardians: {
        entries: [
          {
            display_name: "Kojo Mensah",
            relationship_type: "parent",
            legal_guardian: "1",
            contact_phone_e164: "+233201119999"
          }
        ]
      }
    }
    assert_response :redirect

    patch register_workspace_students_path, params: {
      step: "additional",
      additional: { notes: "Sibling registration path" }
    }
    assert_response :redirect

    assert_difference -> { Student.where(school_id: @school.id).count }, 1 do
      post register_complete_workspace_students_path
    end
    student = Student.find_by!(school_id: @school.id, student_identifier: "STU-FG-1")
    assert_nil student.user_id
    assert_equal 1, student.enrolments.active.count
    assert student.enrolments.active.first.current_placement.present?
    assert_equal 1, student.guardians.count
    refute student.guardian_relationships.first.portal_access_authorized?
  end

  test "cross tenant student access is rejected" do
    foreign = Student.create!(
      organisation: @graph[:org_b],
      school: @graph[:school_b1],
      given_name: "Foreign",
      family_name: "Student",
      status: "active"
    )
    get workspace_student_path(foreign)
    assert_redirected_to workspace_students_path
  end

  test "staff record can exist without membership and receive invitation" do
    post workspace_staff_members_path, params: {
      staff_member: {
        display_name: "Efua Staff FG",
        staff_category: "teacher",
        employment_status: "active",
        contact_phone_e164: "+233209998877"
      }
    }
    staff = StaffMember.find_by!(school_id: @school.id, display_name: "Efua Staff FG")
    assert_nil staff.user_id
    assert_redirected_to workspace_staff_member_path(staff)

    assert_difference -> { Invitation.where(organisation_id: @organisation.id).count }, 1 do
      post invite_workspace_staff_member_path(staff), params: { phone: staff.contact_phone_e164, role_key: "teacher" }
    end
  end

  test "dashboard and navigation expose people and academic structure" do
    get workspace_path
    assert_response :success
    assert_match(/Students|Academic years|Teachers/, response.body)
  end
end
