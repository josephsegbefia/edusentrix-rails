# frozen_string_literal: true

require "test_helper"

class Timetable::FoundationTest < ActiveSupport::TestCase
  include PlatformFixtureHelper

  setup do
    @graph = build_org_graph!
    @school = @graph[:school_a1]
    @year = AcademicYear.create!(organisation: @graph[:org_a], school: @school, name: "2026/27 TT", status: "active", starts_on: Date.new(2026, 9, 1), ends_on: Date.new(2027, 7, 31))
    @level = EducationLevel.create!(organisation: @graph[:org_a], school: @school, country_code: "GH", key: "p6", name: "P6", band: "primary", position: 6, status: "active")
    @klass = ClassSection.create!(organisation: @graph[:org_a], school: @school, campus: @graph[:campus_a1_main], education_level: @level, academic_year: @year, name: "P6A", status: "active")
    @subject = Subject.create!(organisation: @graph[:org_a], school: @school, name: "Math", status: "active")
    SubjectOffering.create!(organisation: @graph[:org_a], school: @school, subject: @subject, academic_year: @year, education_level: @level, status: "active")
    @staff = StaffMember.create!(organisation: @graph[:org_a], school: @school, campus: @graph[:campus_a1_main], display_name: "Teacher Ama", staff_category: "teacher", employment_status: "active")
  end

  test "calendar periods are distinct from academic periods and enforce teaching slot rules" do
    calendar = Timetable::Calendar.create!(
      organisation: @graph[:org_a], school: @school, academic_year: @year,
      name: "Main grid", status: "draft", teaching_days: [ 1, 2, 3, 4, 5 ]
    )
    teaching = calendar.time_slots.create!(code: "P1", label: "Period 1", slot_kind: "teaching", position: 1, starts_at_local: "08:00", ends_at_local: "08:40", duration_minutes: 40)
    brk = calendar.time_slots.create!(code: "BRK", label: "Break", slot_kind: "break", position: 2, starts_at_local: "08:40", ends_at_local: "09:00", duration_minutes: 20)
    version = calendar.versions.create!(organisation: @graph[:org_a], school: @school, version_number: 1, status: "draft", source: "manual")

    ok = version.allocations.create!(time_slot: teaching, day_of_week: 1, class_section: @klass, subject: @subject, staff_member: @staff, source: "manual")
    assert ok.persisted?

    bad = version.allocations.new(time_slot: brk, day_of_week: 1, class_section: @klass, subject: @subject, source: "manual")
    assert_not bad.valid?
  end

  test "hard teacher double booking is detected and blocks publish" do
    calendar = Timetable::Calendar.create!(organisation: @graph[:org_a], school: @school, academic_year: @year, name: "Grid", status: "draft", teaching_days: [ 1 ])
    slot = calendar.time_slots.create!(code: "P1", label: "P1", slot_kind: "teaching", position: 1, starts_at_local: "08:00", ends_at_local: "08:40", duration_minutes: 40)
    other = ClassSection.create!(organisation: @graph[:org_a], school: @school, campus: @graph[:campus_a1_main], education_level: @level, academic_year: @year, name: "P6B", status: "active")
    version = calendar.versions.create!(organisation: @graph[:org_a], school: @school, version_number: 1, status: "draft", source: "manual")
    version.allocations.create!(time_slot: slot, day_of_week: 1, class_section: @klass, subject: @subject, staff_member: @staff, source: "manual")
    version.allocations.create!(time_slot: slot, day_of_week: 1, class_section: other, subject: @subject, staff_member: @staff, source: "manual")

    result = Timetable::ConflictDetector.new(version: version).call
    assert result.hard_count.positive?
    assert_raises(Timetable::Publisher::Unavailable) do
      Timetable::Publisher.new(actor: nil).publish!(version: version)
    end
    assert_equal "draft", version.reload.status
  end

  test "constraint registry refuses hard-to-soft downgrade" do
    rule = Timetable::ConstraintRule.new(
      organisation: @graph[:org_a], school: @school,
      code: "teacher_double_booking", severity: "soft", status: "active"
    )
    assert_not rule.valid?
  end

  test "readiness does not require students" do
    readiness = Timetable::Readiness.new(school: @school, academic_year: @year)
    students = readiness.checks.find { |c| c.key == "students" }
    assert students.ready
    assert_not students.required
    assert_includes students.detail, "Not required"
    assert_not Solutions::Catalogue.implemented?("timetable")
    assert_not readiness.ready_for_generation?
  end

  test "teacher cannot gain generate permission from entitlement alone" do
    teacher = create_user!(name: "T", email: "t-tt@example.com")
    membership = create_membership!(user: teacher, organisation: @graph[:org_a], scope_type: "school", school: @school, roles: %w[teacher])
    entitle!(organisation: @graph[:org_a], school: @school, solution_key: "timetable")
    gate = Authorization::Gate.new(actor: teacher, membership: membership, organisation: @graph[:org_a], school: @school)
    assert gate.allow?("timetable.read")
    assert_not gate.allow?("timetable.generate")
    assert_not gate.allow?("timetable.publish")
  end
end
