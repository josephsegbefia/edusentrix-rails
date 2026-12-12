# frozen_string_literal: true

require "test_helper"

class Workspace::TeachingAccessTest < ActionDispatch::IntegrationTest
  include PlatformFixtureHelper

  setup do
    @graph = build_org_graph!
    @school = @graph[:school_a1]
    @year = AcademicYear.create!(organisation: @graph[:org_a], school: @school, name: "2026/27 Teach", status: "active", starts_on: Date.new(2026, 9, 1), ends_on: Date.new(2027, 7, 31))
    @level = EducationLevel.create!(organisation: @graph[:org_a], school: @school, country_code: "GH", key: "p5-teach", name: "P5", band: "primary", position: 5, status: "active")

    @klass = ClassSection.create!(organisation: @graph[:org_a], school: @school, campus: @graph[:campus_a1_main], education_level: @level, academic_year: @year, name: "P5A", status: "active")
    @other = ClassSection.create!(organisation: @graph[:org_a], school: @school, campus: @graph[:campus_a1_main], education_level: @level, academic_year: @year, name: "P5B", status: "active")
    @teacher_user = create_user!(name: "Teach", email: "teach-access@example.com", phone: "+233200000101")
    @membership = create_membership!(user: @teacher_user, organisation: @graph[:org_a], scope_type: "school", school: @school, roles: %w[teacher])
    @staff = StaffMember.create!(organisation: @graph[:org_a], school: @school, campus: @graph[:campus_a1_main], display_name: "Teach Ama", staff_category: "teacher", employment_status: "active", user_id: @teacher_user.id)
    TeachingAssignment.create!(organisation: @graph[:org_a], school: @school, staff_member: @staff, academic_year: @year, class_section: @klass, assignment_role: "class_teacher", status: "active")
    @mine = Student.create!(organisation: @graph[:org_a], school: @school, given_name: "Mine", family_name: "Student", status: "active")
    @theirs = Student.create!(organisation: @graph[:org_a], school: @school, given_name: "Other", family_name: "Student", status: "active")
    enrol!(@mine, @klass)
    enrol!(@theirs, @other)
    sign_in_as!(@teacher_user, @membership)
  end

  test "teacher can open teaching workspace and sees only assigned roster" do
    get workspace_teaching_classes_path
    assert_response :success
    assert_match @klass.name, response.body

    get workspace_teaching_students_path
    assert_response :success
    assert_match "Mine Student", response.body
    assert_no_match "Other Student", response.body
  end

  test "teacher cannot access billing invoices" do
    get workspace_billing_invoices_path
    assert_response :redirect
  end

  test "teacher cannot manage students directory" do
    get workspace_students_path
    assert_response :redirect
  end

  private

  def sign_in_as!(user, membership)
    issue = Auth::SessionManager.create_session!(user: user, membership: membership)
    cookies[Auth::SessionManager::COOKIE_NAME] = issue.raw_token
  end

  def enrol!(student, klass)
    enrolment = Enrolment.create!(
      organisation: @graph[:org_a], school: @school, campus: @graph[:campus_a1_main],
      student: student, academic_year: @year, status: "active", enrolled_on: Date.new(2026, 9, 1)
    )
    ClassPlacement.create!(
      organisation: @graph[:org_a], school: @school, enrolment: enrolment, class_section: klass,
      status: "current", placed_on: Date.new(2026, 9, 1)
    )
  end
end
