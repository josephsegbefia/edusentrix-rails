# frozen_string_literal: true

require "test_helper"

class Timetable::ConfigurationReadinessTest < ActiveSupport::TestCase
  include PlatformFixtureHelper

  setup do
    @graph = build_org_graph!
    @school = @graph[:school_a1]
    @year = AcademicYear.create!(organisation: @graph[:org_a], school: @school, name: "2026/27 CFG", status: "active", starts_on: Date.new(2026, 9, 1), ends_on: Date.new(2027, 7, 31))
    @level = EducationLevel.create!(organisation: @graph[:org_a], school: @school, country_code: "GH", key: "p6-cfg", name: "P6", band: "primary", position: 6, status: "active")
    @klass = ClassSection.create!(organisation: @graph[:org_a], school: @school, campus: @graph[:campus_a1_main], education_level: @level, academic_year: @year, name: "P6CFG", status: "active")

    @subject = Subject.create!(organisation: @graph[:org_a], school: @school, name: "Science", status: "active")
    SubjectOffering.create!(organisation: @graph[:org_a], school: @school, subject: @subject, academic_year: @year, education_level: @level, status: "active")
    @staff = StaffMember.create!(organisation: @graph[:org_a], school: @school, campus: @graph[:campus_a1_main], display_name: "Sci Teacher", staff_category: "teacher", employment_status: "active")
    TeachingAssignment.create!(organisation: @graph[:org_a], school: @school, staff_member: @staff, academic_year: @year, class_section: @klass, subject: @subject, assignment_role: "subject_teacher", status: "active")
    @calendar = Timetable::Calendar.create!(organisation: @graph[:org_a], school: @school, academic_year: @year, name: "Main", status: "draft", teaching_days: [ 1, 2, 3, 4, 5 ])
  end

  test "students are optional and missing periods block readiness" do
    readiness = Timetable::ConfigurationReadiness.new(calendar: @calendar)
    students = readiness.checks.find { |c| c.key == "students" }
    assert_equal :optional, students.status
    assert_not students.required
    assert_equal :missing, readiness.status
  end

  test "school day foundation is replaced by scheduling foundation check" do
    @calendar.time_slots.create!(code: "P1", label: "Period 1", slot_kind: "teaching", position: 1, starts_at_local: "08:00", ends_at_local: "08:40", duration_minutes: 40)
    @calendar.lesson_requirements.create!(class_section: @klass, subject: @subject, lessons_per_week: 3)
    readiness = Timetable::ConfigurationReadiness.new(calendar: @calendar)
    assert_nil readiness.checks.find { |c| c.key == "school_day" }
    foundation = readiness.checks.find { |c| c.key == "scheduling_foundation" }
    assert foundation
    assert_not readiness.ready_for_generation_request?
  end

  test "generation input uses ed2-07s.1 and omits school day structures" do
    @calendar.time_slots.create!(code: "P1", label: "Period 1", slot_kind: "teaching", position: 1, starts_at_local: "08:00", ends_at_local: "08:40", duration_minutes: 40)
    @calendar.lesson_requirements.create!(class_section: @klass, subject: @subject, lessons_per_week: 3)
    snapshot = Timetable::GenerationInputBuilder.new(calendar: @calendar).call
    assert_equal "ed2-07s.1", snapshot["schema_version"]
    assert_includes Timetable::GenerationInputBuilder::COMPATIBLE_WITH, "ed2-07b.1"
    assert_includes Timetable::GenerationInputBuilder::COMPATIBLE_WITH, "ed2-07s.1"
    assert_not snapshot.key?("school_day_structures")
    assert snapshot.key?("effective_routines")
    assert snapshot["lesson_requirements"].any?
    assert snapshot["eligible_teachers"].any?
    assert_not snapshot.to_s.include?("guardian")
  end

  test "overlapping teaching periods are invalid" do
    @calendar.time_slots.create!(code: "P1", label: "P1", slot_kind: "teaching", position: 1, starts_at_local: "08:00", ends_at_local: "08:40", duration_minutes: 40)
    @calendar.time_slots.create!(code: "P2", label: "P2", slot_kind: "teaching", position: 2, starts_at_local: "08:20", ends_at_local: "09:00", duration_minutes: 40)
    result = Timetable::ConfigurationValidator.new(calendar: @calendar).call
    assert_not result.ok
    assert result.issues.any? { |i| i.code == "period_overlap" }
  end

  test "flexible-only school does not require numbered periods for manual readiness" do
    actor = create_user!(name: "Flex Admin", email: "flex-admin-#{SecureRandom.hex(4)}@example.com")
    routine = SchedulingRoutine.create!(
      organisation: @graph[:org_a], school: @school, name: "Flex", status: "draft", approach: "flexible",
      timezone: @school.timezone, teaching_starts_at_local: "09:00", teaching_ends_at_local: "15:00"
    )
    routine.intervals.create!(
      classification: "flexible_teaching", label: "Window", starts_at_local: "09:00", ends_at_local: "15:00",
      duration_minutes: 360, placement_rule: "flexible_window", position: 0
    )
    routine.assignments.create!(organisation: @graph[:org_a], school: @school, weekdays: [ 1, 2, 3, 4, 5 ], status: "active")
    Scheduling::RoutineLifecycle.new(routine: routine, actor: actor).confirm!

    readiness = Timetable::ConfigurationReadiness.new(calendar: @calendar)
    periods = readiness.checks.find { |c| c.key == "periods" }
    assert_equal :optional, periods.status
    assert_not periods.required
    assert readiness.ready_for_manual_scheduling?
    assert_not readiness.ready_for_generation_request?
  end
end
