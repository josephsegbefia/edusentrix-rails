# frozen_string_literal: true

require "test_helper"

module People
  class StaffDirectoryTest < ActiveSupport::TestCase
    setup do
      @graph = build_org_graph!
      @organisation = @graph[:org_a]
      @school = @graph[:school_a1]
      @campus = @graph[:campus_a1_main]
      Institutions::EducationLevelSeeder.seed_for_school!(@school)
      @year = AcademicYear.create!(
        organisation: @organisation, school: @school, name: "Staff Dir Year",
        starts_on: Date.new(2026, 9, 1), ends_on: Date.new(2027, 7, 31), status: "active"
      )
      @level = @school.education_levels.active.first
      @teacher = StaffMember.create!(
        organisation: @organisation, school: @school, campus: @campus,
        display_name: "Ama Teacher", staff_category: "teacher", employment_status: "active",
        contact_email: "ama@school.test", employee_code: "T001"
      )
      @inactive = StaffMember.create!(
        organisation: @organisation, school: @school,
        display_name: "Idle Staff", staff_category: "support", employment_status: "inactive"
      )
      @subject = Subject.create!(
        organisation: @organisation, school: @school, name: "Mathematics", code: "MATH", status: "active"
      )
      @section = ClassSection.create!(
        organisation: @organisation, school: @school, campus: @campus, academic_year: @year,
        education_level: @level, name: "Primary 5 A", status: "active", class_teacher: @teacher
      )
      TeachingAssignment.create!(
        organisation: @organisation, school: @school, staff_member: @teacher, academic_year: @year,
        subject: @subject, assignment_role: "subject_teacher", status: "active"
      )
    end

    test "rows include subjects and homeroom" do
      directory = People::StaffDirectory.new(school: @school, organisation: @organisation)
      row = directory.rows.find { |item| item.staff.id == @teacher.id }

      assert row
      assert_includes row.subject_names, "Mathematics"
      assert_includes row.homeroom_names, "Primary 5 A"
    end

    test "tabs filter employment and homeroom" do
      active = People::StaffDirectory.new(school: @school, organisation: @organisation, params: { tab: "active" })
      inactive = People::StaffDirectory.new(school: @school, organisation: @organisation, params: { tab: "inactive" })
      homeroom = People::StaffDirectory.new(school: @school, organisation: @organisation, params: { tab: "homeroom" })

      assert_includes active.rows.map { |row| row.staff.id }, @teacher.id
      refute_includes active.rows.map { |row| row.staff.id }, @inactive.id
      assert_includes inactive.rows.map { |row| row.staff.id }, @inactive.id
      assert_equal [ @teacher.id ], homeroom.rows.map { |row| row.staff.id }
    end

    test "stats and export use real data" do
      directory = People::StaffDirectory.new(school: @school, organisation: @organisation)
      stats = directory.stats.index_by(&:key)

      assert_operator stats["total"].value, :>=, 2
      assert_operator stats["homeroom"].value, :>=, 1
      csv = People::StaffCsvExporter.new(directory: directory).call
      assert_includes csv, "Ama Teacher"
      assert_includes csv, "Mathematics"
      assert_includes csv, "Primary 5 A"
    end
  end
end
