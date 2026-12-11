# frozen_string_literal: true

require "test_helper"

class Academics::EffectiveSubjectOfferingsTest < ActiveSupport::TestCase
  include PlatformFixtureHelper

  setup do
    @graph = build_org_graph!
    @school = @graph[:school_a1]
    @year = AcademicYear.create!(organisation: @graph[:org_a], school: @school, name: "2026/27", status: "active", starts_on: Date.new(2026, 9, 1), ends_on: Date.new(2027, 7, 31))
    @level = EducationLevel.create!(organisation: @graph[:org_a], school: @school, country_code: "GH", key: "jhs1", name: "JHS 1", band: "junior_secondary", position: 1, status: "active")
    @klass = ClassSection.create!(organisation: @graph[:org_a], school: @school, campus: @graph[:campus_a1_main], education_level: @level, academic_year: @year, name: "JHS 1A", status: "active")
    @math = Subject.create!(organisation: @graph[:org_a], school: @school, name: "Mathematics", status: "active")
    @eng = Subject.create!(organisation: @graph[:org_a], school: @school, name: "English", status: "active")
    @sci = Subject.create!(organisation: @graph[:org_a], school: @school, name: "Science", status: "active")
  end

  test "deduplicates level-wide and class-specific offerings for the same subject" do
    level_math = SubjectOffering.create!(organisation: @graph[:org_a], school: @school, subject: @math, academic_year: @year, education_level: @level, status: "active")
    class_math = SubjectOffering.create!(organisation: @graph[:org_a], school: @school, subject: @math, academic_year: @year, class_section: @klass, status: "active")
    SubjectOffering.create!(organisation: @graph[:org_a], school: @school, subject: @eng, academic_year: @year, education_level: @level, status: "active")
    SubjectOffering.create!(organisation: @graph[:org_a], school: @school, subject: @sci, academic_year: @year, class_section: @klass, status: "active")
    SubjectOffering.create!(organisation: @graph[:org_a], school: @school, subject: @sci, academic_year: @year, education_level: @level, status: "archived")

    entries = Academics::EffectiveSubjectOfferings.new(school: @school, academic_year: @year, class_section: @klass).entries
    assert_equal 3, entries.size
    math = entries.find { |e| e.subject_id == @math.id }
    assert_equal "class_specific", math.source
    assert_equal class_math.id, math.offering_id
    refute_equal level_math.id, math.offering_id
    assert entries.map(&:subject_id).uniq.size == entries.size
  end
end
