# frozen_string_literal: true

require "test_helper"

module Academics
  class H4BAcademicInstitutionalTest < ActiveSupport::TestCase
    setup do
      @graph = build_org_graph!
      @org = @graph[:org_a]
      @school = @graph[:school_a1]
      @campus = @graph[:campus_a1_main]
      @year = AcademicYear.create!(
        organisation: @org, school: @school, name: "2025/26",
        starts_on: Date.new(2025, 9, 1), ends_on: Date.new(2026, 7, 31), status: "draft"
      )
      @level = EducationLevel.create!(
        organisation: @org, school: @school, country_code: "GH",
        key: "p1", name: "Primary 1", band: "primary", position: 1, status: "active"
      )
      @class = ClassSection.create!(
        organisation: @org, school: @school, campus: @campus,
        academic_year: @year, education_level: @level, name: "Primary 1 A", status: "active"
      )
      @subject = Subject.create!(organisation: @org, school: @school, name: "Mathematics", status: "active")
      @teacher = StaffMember.create!(
        organisation: @org, school: @school, display_name: "Ada Teacher",
        staff_category: "teacher", employment_status: "active"
      )
      @assigner = TeachingAssigner.new(organisation: @org, school: @school)
    end

    test "period planner rejects overlapping periods" do
      AcademicPeriod.create!(
        organisation: @org, school: @school, academic_year: @year,
        name: "Term 1", starts_on: Date.new(2025, 9, 1), ends_on: Date.new(2025, 12, 15),
        period_kind: "term", position: 1, status: "planned"
      )
      overlapping = AcademicPeriod.new(
        organisation: @org, school: @school, academic_year: @year,
        name: "Term 2", starts_on: Date.new(2025, 12, 1), ends_on: Date.new(2026, 3, 30),
        period_kind: "term", position: 2, status: "planned"
      )
      rows = [
        Academics::PeriodPlanner.period_row_from(AcademicPeriod.where(academic_year_id: @year.id).first),
        Academics::PeriodPlanner.period_row_from(overlapping)
      ]
      errors = Academics::PeriodPlanner.validate_rows(rows, year_starts: @year.starts_on, year_ends: @year.ends_on)
      assert errors.any? { |message| message.include?("overlaps") }
    end

    test "year date shrink rejects when periods no longer fit" do
      AcademicPeriod.create!(
        organisation: @org, school: @school, academic_year: @year,
        name: "Term 1", starts_on: Date.new(2025, 9, 1), ends_on: Date.new(2026, 7, 20),
        period_kind: "term", position: 1, status: "planned"
      )
      lifecycle = AcademicYearLifecycle.new(organisation: @org, school: @school)
      error = assert_raises(AcademicYearLifecycle::Error) do
        lifecycle.update_attributes!(@year, ends_on: Date.new(2026, 6, 30))
      end
      assert_includes error.message, "must fall within the academic year"
    end

    test "assign rejects inactive non-teaching staff" do
      admin = StaffMember.create!(
        organisation: @org, school: @school, display_name: "Office Admin",
        staff_category: "administrator", employment_status: "active"
      )
      assert_raises(TeachingAssigner::Error) do
        @assigner.assign!(staff_member: admin, academic_year: @year, class_section: @class)
      end

      @teacher.update!(employment_status: "inactive")
      assert_raises(TeachingAssigner::Error) do
        @assigner.assign!(staff_member: @teacher, academic_year: @year, class_section: @class, subject: @subject)
      end
    end

    test "subject assignment requires active offering" do
      assert_raises(TeachingAssigner::Error) do
        @assigner.assign!(
          staff_member: @teacher,
          academic_year: @year,
          class_section: @class,
          subject: @subject,
          assignment_role: "subject_teacher"
        )
      end

      SubjectOffering.create!(
        organisation: @org, school: @school, subject: @subject, academic_year: @year,
        education_level: @level, status: "active"
      )
      assignment = @assigner.assign!(
        staff_member: @teacher,
        academic_year: @year,
        class_section: @class,
        subject: @subject,
        assignment_role: "subject_teacher"
      )
      assert_equal "active", assignment.status
    end

    test "sync_class_teacher and direct assign share assignment state" do
      SubjectOffering.create!(
        organisation: @org, school: @school, subject: @subject, academic_year: @year,
        education_level: @level, status: "active"
      )
      @assigner.sync_class_teacher!(class_section: @class, staff_member: @teacher)
      assert_equal @teacher.id, @class.reload.class_teacher_staff_member_id

      direct = @assigner.assign!(
        staff_member: @teacher,
        academic_year: @year,
        class_section: @class,
        subject: @subject
      )
      assert_equal 1, TeachingAssignment.where(
        staff_member_id: @teacher.id,
        class_section_id: @class.id,
        subject_id: @subject.id,
        status: "active"
      ).count
      assert_equal direct.id, TeachingAssignment.find_by!(
        staff_member_id: @teacher.id,
        class_section_id: @class.id,
        subject_id: @subject.id,
        assignment_role: "subject_teacher"
      ).id
    end

    test "catalogue offerings ignore classes outside target year" do
      old_year = AcademicYear.create!(
        organisation: @org, school: @school, name: "2024/25",
        starts_on: Date.new(2024, 9, 1), ends_on: Date.new(2025, 7, 31), status: "archived"
      )
      old_class = ClassSection.create!(
        organisation: @org, school: @school, campus: @campus,
        academic_year: old_year, education_level: @level, name: "Primary 1 Old", status: "active"
      )
      result = SubjectCatalogueSetup.new(organisation: @org, school: @school).create_offerings!(
        subject_ids: [ @subject.id ],
        academic_year: @year,
        education_level_ids: [ @level.id ],
        class_section_ids: [ @class.id, old_class.id ]
      )
      linked = result[:created].filter_map(&:class_section_id)
      assert_includes linked, @class.id
      refute_includes linked, old_class.id
    end
  end
end