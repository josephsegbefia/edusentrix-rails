# frozen_string_literal: true

require "test_helper"

module People
  class StudentEnrolmentManagerTest < ActiveSupport::TestCase
    setup do
      @graph = build_org_graph!
      @school = @graph[:school_a1]
      @org = @graph[:org_a]
      @campus = @graph[:campus_a1_main]
      @other_campus = @graph[:campus_a1_east]
      @manager = StudentEnrolmentManager.new(organisation: @org, school: @school)
      Institutions::EducationLevelSeeder.seed_for_school!(@school)
      @year = AcademicYear.create!(
        organisation: @org, school: @school, name: "H4C Year",
        starts_on: Date.new(2026, 9, 1), ends_on: Date.new(2027, 7, 31), status: "active"
      )
      @level = @school.education_levels.active.first
      @class_a = ClassSection.create!(
        organisation: @org, school: @school, campus: @campus, academic_year: @year,
        education_level: @level, name: "P5A", status: "active"
      )
      @class_b = ClassSection.create!(
        organisation: @org, school: @school, campus: @campus, academic_year: @year,
        education_level: @level, name: "P5B", status: "active"
      )
      @student = Student.create!(
        organisation: @org, school: @school, given_name: "Unplaced", family_name: "Learner", status: "active"
      )
    end

    test "enrol! creates active enrolment for unplaced student" do
      enrolment = @manager.enrol!(student: @student, campus: @campus, academic_year: @year, enrolled_on: Date.new(2026, 9, 3))
      assert_equal "active", enrolment.status
      assert_equal @campus.id, @student.reload.primary_campus_id
    end

    test "change_class! preserves historical placement" do
      enrolment = @manager.enrol!(student: @student, campus: @campus, academic_year: @year)
      first = @manager.assign_class!(enrolment: enrolment, class_section: @class_a, placed_on: Date.new(2026, 9, 4))
      second = @manager.change_class!(enrolment: enrolment, class_section: @class_b, placed_on: Date.new(2026, 10, 1))

      assert_equal "historical", first.reload.status
      assert_equal "current", second.status
      assert_equal 2, enrolment.class_placements.count
    end
  end
end