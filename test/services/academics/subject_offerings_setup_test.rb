# frozen_string_literal: true

require "test_helper"

module Academics
  class SubjectOfferingsSetupTest < ActiveSupport::TestCase
    setup do
      @graph = build_org_graph!
      @organisation = @graph[:org_a]
      @school = @graph[:school_a1]
      @campus = @graph[:campus_a1_main]
      Institutions::EducationLevelSeeder.seed_for_school!(@school)
      @year = AcademicYear.create!(
        organisation: @organisation, school: @school, name: "Offerings Year",
        starts_on: Date.new(2026, 9, 1), ends_on: Date.new(2027, 7, 31), status: "active"
      )
      @levels = @school.education_levels.active.where(band: "primary").ordered.limit(2)
      @levels.each do |level|
        ClassSection.create!(
          organisation: @organisation, school: @school, campus: @campus, academic_year: @year,
          education_level: level, name: "#{level.name} A", status: "active"
        )
      end
      @setup = Academics::SubjectOfferingsSetup.new(organisation: @organisation, school: @school)
    end

    test "creates subjects and level offerings" do
      result = @setup.call!(
        academic_year: @year,
        education_level_ids: @levels.map(&:id),
        subject_names: %w[Mathematics English],
        assign_to_classes: false
      )

      assert_equal 2, result.subjects_created.size
      assert_equal @levels.size * 2, result.offerings_created.size
      assert_equal 0, result.classes_linked
      assert Subject.exists?(school_id: @school.id, name: "Mathematics")
      assert SubjectOffering.exists?(school_id: @school.id, education_level_id: @levels.first.id, class_section_id: nil)
    end

    test "assigns offerings to matching class groups when enabled" do
      result = @setup.call!(
        academic_year: @year,
        education_level_ids: @levels.map(&:id),
        subject_names: %w[Science],
        assign_to_classes: true
      )

      assert_operator result.classes_linked, :>=, 2
      assert SubjectOffering.where(school_id: @school.id).where.not(class_section_id: nil).exists?
    end

    test "supports custom subjects and skips duplicate offerings" do
      first = @setup.call!(
        academic_year: @year,
        education_level_ids: [ @levels.first.id ],
        subject_names: [],
        custom_subjects: [ { "name" => "Robotics", "code" => "ROBO" } ],
        assign_to_classes: false
      )
      second = @setup.call!(
        academic_year: @year,
        education_level_ids: [ @levels.first.id ],
        subject_names: [],
        custom_subjects: [ { "name" => "Robotics", "code" => "ROBO" } ],
        assign_to_classes: false
      )

      assert_equal 1, first.subjects_created.size
      assert_equal "ROBO", Subject.find_by!(school_id: @school.id, name: "Robotics").code
      assert_equal 0, second.subjects_created.size
      assert_operator second.offerings_skipped, :>=, 1
    end

    test "requires grades and subjects" do
      assert_raises(Academics::SubjectOfferingsSetup::Error) do
        @setup.call!(academic_year: @year, education_level_ids: [], subject_names: %w[Mathematics])
      end
      assert_raises(Academics::SubjectOfferingsSetup::Error) do
        @setup.call!(academic_year: @year, education_level_ids: @levels.map(&:id), subject_names: [])
      end
    end
  end
end
