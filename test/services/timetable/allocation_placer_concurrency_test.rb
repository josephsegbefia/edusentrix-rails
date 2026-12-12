# frozen_string_literal: true

require "test_helper"

class Timetable::AllocationPlacerConcurrencyTest < ActiveSupport::TestCase
  include PlatformFixtureHelper

  setup do
    @graph = build_org_graph!
    @school = @graph[:school_a1]
    @year = AcademicYear.create!(organisation: @graph[:org_a], school: @school, name: "2026 Conc", status: "active", starts_on: Date.new(2026, 9, 1), ends_on: Date.new(2027, 7, 31))
    @level = EducationLevel.create!(organisation: @graph[:org_a], school: @school, country_code: "GH", key: "conc", name: "Conc", band: "primary", position: 1, status: "active")
    @k1 = ClassSection.create!(organisation: @graph[:org_a], school: @school, campus: @graph[:campus_a1_main], education_level: @level, academic_year: @year, name: "C1", status: "active")
    @k2 = ClassSection.create!(organisation: @graph[:org_a], school: @school, campus: @graph[:campus_a1_main], education_level: @level, academic_year: @year, name: "C2", status: "active")
    @subject = Subject.create!(organisation: @graph[:org_a], school: @school, name: "ConcSub", status: "active")
    @staff = StaffMember.create!(organisation: @graph[:org_a], school: @school, campus: @graph[:campus_a1_main], display_name: "Conc T", staff_category: "teacher", employment_status: "active")
    @calendar = Timetable::Calendar.create!(organisation: @graph[:org_a], school: @school, academic_year: @year, name: "Conc", status: "draft", teaching_days: [ 1 ])
    @version = @calendar.versions.create!(organisation: @graph[:org_a], school: @school, version_number: 1, status: "draft", source: "manual")
  end

  test "second overlapping placement for same teacher is rejected" do
    Timetable::AllocationPlacer.new(version: @version).place!(
      day_of_week: 1,
      class_section_id: @k1.id,
      subject_id: @subject.id,
      staff_member_id: @staff.id,
      starts_at_local: "09:00",
      ends_at_local: "09:40",
      source: "manual"
    )

    assert_raises(Timetable::AllocationPlacer::ConflictError) do
      Timetable::AllocationPlacer.new(version: @version).place!(
        day_of_week: 1,
        class_section_id: @k2.id,
        subject_id: @subject.id,
        staff_member_id: @staff.id,
        starts_at_local: "09:20",
        ends_at_local: "10:00",
        source: "manual"
      )
    end

    assert_equal 1, @version.allocations.count
  end

  test "adjacent non-overlapping placements both succeed" do
    Timetable::AllocationPlacer.new(version: @version).place!(
      day_of_week: 1,
      class_section_id: @k1.id,
      subject_id: @subject.id,
      staff_member_id: @staff.id,
      starts_at_local: "09:00",
      ends_at_local: "09:40",
      source: "manual"
    )
    Timetable::AllocationPlacer.new(version: @version).place!(
      day_of_week: 1,
      class_section_id: @k2.id,
      subject_id: @subject.id,
      staff_member_id: @staff.id,
      starts_at_local: "09:40",
      ends_at_local: "10:20",
      source: "manual"
    )
    assert_equal 2, @version.allocations.count
  end
end
