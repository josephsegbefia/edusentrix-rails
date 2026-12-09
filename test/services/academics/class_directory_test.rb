# frozen_string_literal: true

require "test_helper"

module Academics
  class ClassDirectoryTest < ActiveSupport::TestCase
    setup do
      @graph = build_org_graph!
      @organisation = @graph[:org_a]
      @school = @graph[:school_a1]
      @campus = @graph[:campus_a1_main]
      Institutions::EducationLevelSeeder.seed_for_school!(@school)
      @year = AcademicYear.create!(
        organisation: @organisation, school: @school, name: "Class Dir Year",
        starts_on: Date.new(2026, 9, 1), ends_on: Date.new(2027, 7, 31), status: "active"
      )
      @level = @school.education_levels.active.find_by(band: "primary") || @school.education_levels.active.first
      @section = ClassSection.create!(
        organisation: @organisation, school: @school, campus: @campus, academic_year: @year,
        education_level: @level, name: "Primary 5 A", status: "active"
      )
      @student = Student.create!(
        organisation: @organisation, school: @school, primary_campus: @campus,
        given_name: "Ama", family_name: "Mensah", status: "active"
      )
      enrolment = Enrolment.create!(
        organisation: @organisation, school: @school, campus: @campus, student: @student,
        academic_year: @year, status: "active", enrolled_on: Date.new(2026, 9, 5)
      )
      ClassPlacement.create!(
        organisation: @organisation, school: @school, enrolment: enrolment,
        class_section: @section, status: "current", placed_on: Date.new(2026, 9, 5)
      )
    end

    test "rows include student counts and level meta" do
      directory = Academics::ClassDirectory.new(school: @school, organisation: @organisation)
      row = directory.rows.find { |item| item.section.id == @section.id }

      assert row
      assert_equal 1, row.student_count
      assert_equal @level.name, row.level_name
      assert_equal Localization::EducationPacks.band_label(@level.band), row.band_label
    end

    test "search matches level name" do
      directory = Academics::ClassDirectory.new(
        school: @school,
        organisation: @organisation,
        params: { q: @level.name.split.first }
      )

      assert_includes directory.rows.map { |row| row.section.id }, @section.id
    end

    test "band filter scopes stages" do
      other_band = (EducationLevel::BANDS - [ @level.band ]).first
      other_level = @school.education_levels.active.find_by(band: other_band) ||
                    EducationLevel.create!(
                      organisation: @organisation, school: @school, country_code: @school.country_code,
                      key: "other-level", name: "Other Level", band: other_band, position: 99, status: "active"
                    )
      other = ClassSection.create!(
        organisation: @organisation, school: @school, campus: @campus, academic_year: @year,
        education_level: other_level, name: "Other Stream", status: "active"
      )

      directory = Academics::ClassDirectory.new(
        school: @school,
        organisation: @organisation,
        params: { band: @level.band }
      )
      ids = directory.rows.map { |row| row.section.id }

      assert_includes ids, @section.id
      refute_includes ids, other.id
    end

    test "stats use real class and student counts" do
      directory = Academics::ClassDirectory.new(school: @school, organisation: @organisation)
      stats = directory.stats.index_by(&:key)

      assert_operator stats["classes"].value, :>=, 1
      assert_operator stats["levels"].value, :>=, 1
      assert_operator stats["students"].value, :>=, 1
    end

    test "export includes class and student count" do
      directory = Academics::ClassDirectory.new(school: @school, organisation: @organisation)
      csv = Academics::ClassCsvExporter.new(directory: directory).call

      assert_includes csv, "Primary 5 A"
      assert_includes csv, @level.name
      assert_match(/,1\n|,1\r\n/, csv)
    end
  end
end
