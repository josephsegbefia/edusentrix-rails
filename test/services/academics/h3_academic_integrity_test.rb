# frozen_string_literal: true

require "test_helper"

module Academics
  class H3AcademicIntegrityTest < ActiveSupport::TestCase
    setup do
      @graph = build_org_graph!
      @org = @graph[:org_a]
      @school = @graph[:school_a1]
      @year = AcademicYear.create!(
        organisation: @org, school: @school, name: "2025/26",
        starts_on: Date.new(2025, 9, 1), ends_on: Date.new(2026, 7, 31), status: "active"
      )
      @old_year = AcademicYear.create!(
        organisation: @org, school: @school, name: "2024/25",
        starts_on: Date.new(2024, 9, 1), ends_on: Date.new(2025, 7, 31), status: "archived"
      )
      @level = EducationLevel.create!(
        organisation: @org, school: @school, country_code: "GH",
        key: "p1", name: "Primary 1", band: "primary", position: 1, status: "active"
      )
      @old_class = ClassSection.create!(
        organisation: @org, school: @school, campus: @graph[:campus_a1_main],
        academic_year: @old_year, education_level: @level, name: "Primary 1 A", status: "active"
      )
      @new_class = ClassSection.create!(
        organisation: @org, school: @school, campus: @graph[:campus_a1_main],
        academic_year: @year, education_level: @level, name: "Primary 1 A", status: "active"
      )
    end

    test "offerings setup only links classes in the target academic year" do
      result = Academics::SubjectOfferingsSetup.new(organisation: @org, school: @school).call!(
        academic_year: @year,
        education_level_ids: [ @level.id ],
        subject_names: [ "Mathematics" ],
        assign_to_classes: true
      )
      linked_ids = SubjectOffering.where(school_id: @school.id, academic_year_id: @year.id)
        .where.not(class_section_id: nil).pluck(:class_section_id)
      assert_includes linked_ids, @new_class.id
      refute_includes linked_ids, @old_class.id
      assert result.classes_linked.positive?
    end

    test "sync_class_teacher archives previous assignment" do
      teacher_a = StaffMember.create!(
        organisation: @org, school: @school, display_name: "Teacher A",
        staff_category: "teacher", employment_status: "active"
      )
      teacher_b = StaffMember.create!(
        organisation: @org, school: @school, display_name: "Teacher B",
        staff_category: "teacher", employment_status: "active"
      )
      assigner = Academics::TeachingAssigner.new(organisation: @org, school: @school)
      assigner.sync_class_teacher!(class_section: @new_class, staff_member: teacher_a)
      assert_equal teacher_a.id, @new_class.reload.class_teacher_staff_member_id
      assert TeachingAssignment.exists?(
        class_section_id: @new_class.id, staff_member_id: teacher_a.id,
        assignment_role: "class_teacher", status: "active"
      )

      assigner.sync_class_teacher!(class_section: @new_class, staff_member: teacher_b)
      assert_equal teacher_b.id, @new_class.reload.class_teacher_staff_member_id
      assert TeachingAssignment.exists?(
        class_section_id: @new_class.id, staff_member_id: teacher_a.id,
        assignment_role: "class_teacher", status: "archived"
      )
      assert TeachingAssignment.exists?(
        class_section_id: @new_class.id, staff_member_id: teacher_b.id,
        assignment_role: "class_teacher", status: "active"
      )

      assigner.sync_class_teacher!(class_section: @new_class, staff_member: nil)
      assert_nil @new_class.reload.class_teacher_staff_member_id
      refute TeachingAssignment.exists?(
        class_section_id: @new_class.id, assignment_role: "class_teacher", status: "active"
      )
    end

    test "setup progress requires current-year offerings" do
      Subject.create!(organisation: @org, school: @school, name: "Science", status: "active")
      progress = Academics::SetupProgress.new(school: @school, helpers: Rails.application.routes.url_helpers)
      subjects_step = progress.steps.find { |step| step.key == "subjects" }
      assert_not subjects_step.complete

      SubjectOffering.create!(
        organisation: @org, school: @school,
        subject: Subject.find_by!(school_id: @school.id, name: "Science"),
        academic_year: @year, education_level: @level, status: "active"
      )
      progress = Academics::SetupProgress.new(school: @school, helpers: Rails.application.routes.url_helpers)
      assert progress.steps.find { |step| step.key == "subjects" }.complete
    end

    test "lifecycle blocks status edits through attribute update" do
      lifecycle = Academics::AcademicYearLifecycle.new(organisation: @org, school: @school)
      assert_raises(Academics::AcademicYearLifecycle::Error) do
        lifecycle.update_attributes!(@year, status: "archived", name: @year.name)
      end
    end

    test "suggest_name skips used letter suffixes" do
      creator = Academics::BulkClassCreator.new(organisation: @org, school: @school)
      ClassSection.create!(
        organisation: @org, school: @school, campus: @graph[:campus_a1_main],
        academic_year: @year, education_level: @level, name: "Primary 1 B", status: "active"
      )
      suggestion = creator.suggest_name(
        level_name: "Primary 1",
        academic_year: @year,
        campus: @graph[:campus_a1_main]
      )
      assert_equal "Primary 1 C", suggestion
    end
  end
end
