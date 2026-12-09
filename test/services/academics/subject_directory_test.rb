# frozen_string_literal: true

require "test_helper"

module Academics
  class SubjectDirectoryTest < ActiveSupport::TestCase
    setup do
      @graph = build_org_graph!
      @organisation = @graph[:org_a]
      @school = @graph[:school_a1]
      @campus = @graph[:campus_a1_main]
      Institutions::EducationLevelSeeder.seed_for_school!(@school)
      @year = AcademicYear.create!(
        organisation: @organisation, school: @school, name: "Subject Dir Year",
        starts_on: Date.new(2026, 9, 1), ends_on: Date.new(2027, 7, 31), status: "active"
      )
      @level = @school.education_levels.active.find_by(band: "primary") || @school.education_levels.active.first
      @subject = Subject.create!(
        organisation: @organisation, school: @school, name: "Mathematics", code: "MATH", status: "active"
      )
      @section = ClassSection.create!(
        organisation: @organisation, school: @school, campus: @campus, academic_year: @year,
        education_level: @level, name: "P5 A", status: "active"
      )
      SubjectOffering.create!(
        organisation: @organisation, school: @school, subject: @subject, academic_year: @year,
        education_level: @level, class_section: @section, status: "active"
      )
    end

    test "rows expose offering and level meta" do
      directory = Academics::SubjectDirectory.new(school: @school, organisation: @organisation)
      row = directory.rows.find { |item| item.subject.id == @subject.id }

      assert row
      assert_equal 1, row.class_count
      assert_includes row.level_names, @level.name
      assert_includes row.bands, @level.band
      assert_equal "core", row.category
    end

    test "band filter keeps offered subjects" do
      other = Subject.create!(
        organisation: @organisation, school: @school, name: "Unused Elective", code: "UE1", status: "active"
      )
      directory = Academics::SubjectDirectory.new(
        school: @school, organisation: @organisation, params: { band: @level.band }
      )
      ids = directory.rows.map { |row| row.subject.id }

      assert_includes ids, @subject.id
      refute_includes ids, other.id
    end

    test "stats count real subjects and class links" do
      directory = Academics::SubjectDirectory.new(school: @school, organisation: @organisation)
      stats = directory.stats.index_by(&:key)

      assert_operator stats["total"].value, :>=, 1
      assert_operator stats["class_links"].value, :>=, 1
    end

    test "export includes subject rows" do
      directory = Academics::SubjectDirectory.new(school: @school, organisation: @organisation)
      csv = Academics::SubjectCsvExporter.new(directory: directory).call

      assert_includes csv, "Mathematics"
      assert_includes csv, "MATH"
      assert_includes csv, @level.name
    end
  end
end
