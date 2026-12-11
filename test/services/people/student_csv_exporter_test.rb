# frozen_string_literal: true

require "test_helper"

module People
  class StudentCsvExporterTest < ActiveSupport::TestCase
    setup do
      @graph = build_org_graph!
      @organisation = @graph[:org_a]
      @school = @graph[:school_a1]
      @campus = @graph[:campus_a1_main]
      Institutions::EducationLevelSeeder.seed_for_school!(@school)
      @year = AcademicYear.create!(
        organisation: @organisation, school: @school, name: "Export Year",
        starts_on: Date.new(2026, 9, 1), ends_on: Date.new(2027, 7, 31), status: "active"
      )
      @level = @school.education_levels.active.first
      @section = ClassSection.create!(
        organisation: @organisation, school: @school, campus: @campus, academic_year: @year,
        education_level: @level, name: "Primary 6 B", status: "active"
      )
    end

    test "current placement columns stay blank without active current placement" do
      student = Student.create!(
        organisation: @organisation, school: @school, primary_campus: @campus,
        given_name: "Historical", family_name: "Only", student_identifier: "HIST01", status: "active"
      )
      past_enrolment = Enrolment.create!(
        organisation: @organisation, school: @school, campus: @campus, student: student,
        academic_year: @year, status: "completed", enrolled_on: Date.new(2024, 9, 1)
      )
      ClassPlacement.create!(
        organisation: @organisation, school: @school, enrolment: past_enrolment,
        class_section: @section, status: "historical", placed_on: Date.new(2024, 9, 1)
      )

      directory = People::StudentDirectory.new(school: @school, organisation: @organisation)
      row = CSV.parse(People::StudentCsvExporter.new(directory: directory).call, headers: true).find do |entry|
        entry["student_identifier"] == "HIST01"
      end

      assert_equal "", row["class"].to_s
      assert_equal "", row["education_level"].to_s
      assert_equal "", row["enrolled_on"].to_s
    end
  end
end