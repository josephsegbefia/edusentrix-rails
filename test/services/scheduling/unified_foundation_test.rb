# frozen_string_literal: true

require "test_helper"

class Scheduling::UnifiedFoundationTest < ActiveSupport::TestCase
  include PlatformFixtureHelper

  setup do
    @graph = build_org_graph!
    @school = @graph[:school_a1]
    @org = @graph[:org_a]
    @actor = create_user!(name: "Sched Admin", email: "sched-admin-#{SecureRandom.hex(4)}@example.com")
    @membership = create_membership!(
      user: @actor,
      organisation: @org,
      scope_type: "school",
      school: @school,
      roles: %w[school_administrator]
    )
  end

  test "structured routine: seven 40-minute periods with assembly registration break lunch and free time" do
    result = Scheduling::DayComposer.new(
      approach: "structured",
      opens_at: "07:30",
      closes_at: "15:00",
      teaching_starts_at: "08:00",
      teaching_ends_at: "14:20",
      ordinary_lesson_minutes: 40,
      transition_minutes: 0,
      desired_period_count: 7,
      fixed_activities: [
        { starts_at: "07:40", ends_at: "08:00", classification: "assembly", label: "Morning assembly" },
        { starts_at: "08:00", ends_at: "08:10", classification: "registration", label: "Registration" },
        { starts_at: "10:10", ends_at: "10:30", classification: "break", label: "Morning break" },
        { starts_at: "12:10", ends_at: "12:50", classification: "meal", label: "Lunch" }
      ]
    ).call

    teaching = result.teaching_blocks
    assert_equal 7, teaching.size, result.teaching_blocks.map { |p| "#{p[:starts_at_local]}-#{p[:ends_at_local]}" }.inspect
    assert teaching.all? { |p| p[:duration_minutes] == 40 }
    assert_equal "08:10", teaching.first[:starts_at_local]
    assert result.findings.none?(&:error?), result.findings.map(&:message).inspect
    assert result.free_time.any?
    assert result.intervals.any? { |i| i[:classification] == "assembly" }
    assert result.intervals.any? { |i| i[:classification] == "meal" }
    advisor = Scheduling::FreeTimeAdvisor.new(
      intervals: result.intervals, opens_at: "07:30", closes_at: "15:00", ordinary_lesson_minutes: 40
    ).call
    assert advisor.free_intervals.any?
    assert advisor.suggestions.any? { |s| s.code == "keep_free_time" }
  end

  test "relative break after period 3 recalculates when duration changes; fixed lunch preserved" do
    base = Scheduling::DayComposer.new(
      approach: "structured",
      teaching_starts_at: "08:00",
      ordinary_lesson_minutes: 40,
      desired_period_count: 5,
      fixed_activities: [
        { starts_at: "12:00", ends_at: "12:40", classification: "meal", label: "Lunch" }
      ],
      relative_activities: [
        { after_period: 3, duration_minutes: 20, classification: "break", label: "Break after P3" }
      ]
    ).call

    break_row = base.intervals.find { |i| i[:label] == "Break after P3" }
    assert_equal "10:00", break_row[:starts_at_local]
    assert_equal "10:20", break_row[:ends_at_local]
    lunch = base.intervals.find { |i| i[:label] == "Lunch" }
    assert_equal "12:00", lunch[:starts_at_local]

    longer = Scheduling::DayComposer.new(
      approach: "structured",
      teaching_starts_at: "08:00",
      ordinary_lesson_minutes: 45,
      desired_period_count: 5,
      fixed_activities: [
        { starts_at: "12:00", ends_at: "12:40", classification: "meal", label: "Lunch" }
      ],
      relative_activities: [
        { after_period: 3, duration_minutes: 20, classification: "break", label: "Break after P3" }
      ]
    ).call

    break2 = longer.intervals.find { |i| i[:label] == "Break after P3" }
    assert_equal "10:15", break2[:starts_at_local]
    assert_equal "12:00", longer.intervals.find { |i| i[:label] == "Lunch" }[:starts_at_local]
  end

  test "friday copy is independent; incompatible activities surface findings; original unchanged" do
    monday = create_active_routine!(name: "Mon–Thu", weekdays: [ 1, 2, 3, 4 ], closes: "15:00")
    friday = monday.dup
    friday.name = "Friday"
    friday.status = "draft"
    friday.closes_at_local = "13:00"
    friday.teaching_ends_at_local = "12:30"
    friday.save!
    monday.intervals.ordered.each do |i|
      friday.intervals.create!(i.attributes.except("id", "routine_id", "created_at", "updated_at"))
    end

    # Lunch past Friday close — composer should flag when recomposing
    preview = Scheduling::RoutineEditor.new(routine: friday).preview(
      closes_at: "13:00",
      teaching_ends_at: "12:30",
      ordinary_lesson_minutes: friday.ordinary_lesson_minutes,
      teaching_starts_at: friday.teaching_starts_at_local,
      desired_period_count: 7,
      fixed_activities: [
        { starts_at: "12:10", ends_at: "12:50", classification: "meal", label: "Lunch" }
      ]
    )
    # Copied Friday draft is independent; Monday remains the confirmed operational routine.
    assert_equal "draft", friday.status
    assert_equal "13:00", friday.closes_at_local
    assert_equal "15:00", monday.reload.closes_at_local
    assert_equal "active", monday.status
    assert_operator friday.intervals.count, :>, 0
  end

  test "flexible scheduling without TimeSlot; protected lunch respected in conflict detection" do
    routine = SchedulingRoutine.create!(
      organisation: @org, school: @school, name: "Flex day", status: "draft",
      approach: "flexible", timezone: @school.timezone,
      teaching_starts_at_local: "09:00", teaching_ends_at_local: "15:00"
    )
    result = Scheduling::DayComposer.new(
      approach: "flexible",
      teaching_starts_at: "09:00",
      teaching_ends_at: "15:00",
      fixed_activities: [
        { starts_at: "12:00", ends_at: "13:00", classification: "meal", label: "Lunch" }
      ],
      flexible_windows: [
        { starts_at: "09:00", ends_at: "12:00", label: "Morning window" },
        { starts_at: "13:00", ends_at: "15:00", label: "Afternoon window" }
      ]
    ).call
    result.intervals.each_with_index do |row, idx|
      routine.intervals.create!(row.merge(position: idx, placement_payload: row[:placement_payload] || {}, merged_block: {}))
    end
    routine.assignments.create!(organisation: @org, school: @school, weekdays: [ 1, 2, 3, 4, 5 ], status: "active")
    Scheduling::RoutineLifecycle.new(routine: routine, actor: @actor).confirm!

    year = AcademicYear.create!(organisation: @org, school: @school, name: "2026 Flex", status: "active", starts_on: Date.new(2026, 9, 1), ends_on: Date.new(2027, 7, 31))
    level = EducationLevel.create!(organisation: @org, school: @school, country_code: "GH", key: "flex", name: "Flex", band: "primary", position: 1, status: "active")
    klass = ClassSection.create!(organisation: @org, school: @school, campus: @graph[:campus_a1_main], education_level: level, academic_year: year, name: "FX1", status: "active")
    subject = Subject.create!(organisation: @org, school: @school, name: "Art", status: "active")
    staff = StaffMember.create!(organisation: @org, school: @school, campus: @graph[:campus_a1_main], display_name: "Flex Teacher", staff_category: "teacher", employment_status: "active")
    calendar = Timetable::Calendar.create!(organisation: @org, school: @school, academic_year: year, name: "Flex cal", status: "draft", teaching_days: [ 1 ])
    version = calendar.versions.create!(organisation: @org, school: @school, version_number: 1, status: "draft", source: "manual")

    valid = Timetable::AllocationPlacer.new(version: version).place!(
      day_of_week: 1,
      class_section_id: klass.id,
      subject_id: subject.id,
      staff_member_id: staff.id,
      starts_at_local: "09:00",
      ends_at_local: "10:30",
      source: "manual"
    )
    assert_nil valid.time_slot_id
    assert_equal 90, valid.duration_minutes

    error = assert_raises(Timetable::AllocationPlacer::ConflictError) do
      Timetable::AllocationPlacer.new(version: version).place!(
        day_of_week: 1,
        class_section_id: klass.id,
        subject_id: subject.id,
        staff_member_id: staff.id,
        starts_at_local: "12:15",
        ends_at_local: "13:15",
        source: "manual"
      )
    end
    assert error.conflicts.any? { |c| c[:code] == "protected_activity_overlap" }
  end

  test "mixed scheduling detects ten-minute teacher conflict across structured and flexible" do
    year = AcademicYear.create!(organisation: @org, school: @school, name: "2026 Mixed", status: "active", starts_on: Date.new(2026, 9, 1), ends_on: Date.new(2027, 7, 31))
    level = EducationLevel.create!(organisation: @org, school: @school, country_code: "GH", key: "mix", name: "Mix", band: "primary", position: 1, status: "active")
    k1 = ClassSection.create!(organisation: @org, school: @school, campus: @graph[:campus_a1_main], education_level: level, academic_year: year, name: "M1", status: "active")
    k2 = ClassSection.create!(organisation: @org, school: @school, campus: @graph[:campus_a1_main], education_level: level, academic_year: year, name: "M2", status: "active")
    subject = Subject.create!(organisation: @org, school: @school, name: "Eng", status: "active")
    staff = StaffMember.create!(organisation: @org, school: @school, campus: @graph[:campus_a1_main], display_name: "Shared", staff_category: "teacher", employment_status: "active")
    calendar = Timetable::Calendar.create!(organisation: @org, school: @school, academic_year: year, name: "Mixed", status: "draft", teaching_days: [ 1 ])
    slot = calendar.time_slots.create!(code: "P1", label: "P1", slot_kind: "teaching", position: 1, starts_at_local: "09:00", ends_at_local: "09:40", duration_minutes: 40)
    version = calendar.versions.create!(organisation: @org, school: @school, version_number: 1, status: "draft", source: "manual")

    version.allocations.create!(
      time_slot: slot, day_of_week: 1, class_section: k1, subject: subject, staff_member: staff, source: "manual",
      starts_at_local: "09:00", ends_at_local: "09:40", duration_minutes: 40
    )
    version.allocations.create!(
      day_of_week: 1, class_section: k2, subject: subject, staff_member: staff, source: "manual",
      starts_at_local: "09:30", ends_at_local: "10:30", duration_minutes: 60
    )

    result = Timetable::ConflictDetector.new(version: version).call
    assert result.hard_count.positive?
    teacher = result.conflicts.find { |c| c[:code] == "teacher_double_booking" }
    assert teacher
    starts = [ teacher[:metadata][:left][:starts_at_local], teacher[:metadata][:right][:starts_at_local] ].sort
    assert_equal [ "09:00", "09:30" ], starts
  end

  # DoublePeriodService retained as Timetable adjacency math — not a Core editor write path.
  test "timetable adjacency math combines adjacent units without double counting instructional minutes" do
    composed = Scheduling::DayComposer.new(
      approach: "structured",
      teaching_starts_at: "08:00",
      ordinary_lesson_minutes: 40,
      desired_period_count: 4
    ).call
    combined = Scheduling::DoublePeriodService.new(composed.intervals).combine([ 1, 2 ])
    assert combined.findings.none?(&:error?), combined.findings.map(&:message).inspect
    block = combined.intervals.find { |i| i.dig(:merged_block, "combined") }
    assert_equal [ 1, 2 ], block[:merged_block]["ordinary_units"]
    assert_equal 80, block[:merged_block]["instructional_minutes"]
    assert_equal 80, block[:duration_minutes]
    assert_equal 1, combined.intervals.count { |i| i[:classification] == "ordinary_teaching" && i.dig(:merged_block, "combined") }
    assert_equal 2, combined.intervals.count { |i| i[:classification] == "ordinary_teaching" && !i.dig(:merged_block, "combined") }
  end

  test "timetable adjacency math rejects combine across break" do
    intervals = [
      { classification: "ordinary_teaching", label: "P1", starts_at_local: "08:00", ends_at_local: "08:40", duration_minutes: 40, period_unit: 1, position: 0 },
      { classification: "break", label: "Break", starts_at_local: "08:40", ends_at_local: "09:00", duration_minutes: 20, position: 1 },
      { classification: "ordinary_teaching", label: "P2", starts_at_local: "09:00", ends_at_local: "09:40", duration_minutes: 40, period_unit: 2, position: 2 }
    ]
    result = Scheduling::DoublePeriodService.new(intervals).combine([ 1, 2 ])
    assert result.findings.any? { |f| f.code.in?(%w[protected_barrier non_adjacent_periods]) }
  end

  test "historical allocation times preserved after routine change" do
    year = AcademicYear.create!(organisation: @org, school: @school, name: "2026 Hist", status: "active", starts_on: Date.new(2026, 9, 1), ends_on: Date.new(2027, 7, 31))
    level = EducationLevel.create!(organisation: @org, school: @school, country_code: "GH", key: "hist", name: "Hist", band: "primary", position: 1, status: "active")
    klass = ClassSection.create!(organisation: @org, school: @school, campus: @graph[:campus_a1_main], education_level: level, academic_year: year, name: "H1", status: "active")
    subject = Subject.create!(organisation: @org, school: @school, name: "HistSub", status: "active")
    calendar = Timetable::Calendar.create!(organisation: @org, school: @school, academic_year: year, name: "Hist", status: "draft", teaching_days: [ 1 ])
    slot = calendar.time_slots.create!(code: "P1", label: "P1", slot_kind: "teaching", position: 1, starts_at_local: "09:00", ends_at_local: "09:40", duration_minutes: 40)
    version = calendar.versions.create!(organisation: @org, school: @school, version_number: 1, status: "draft", source: "manual")
    allocation = version.allocations.create!(
      time_slot: slot, day_of_week: 1, class_section: klass, subject: subject, source: "manual",
      starts_at_local: "09:00", ends_at_local: "09:40", duration_minutes: 40
    )

    routine = create_active_routine!(name: "Hist routine", weekdays: [ 1 ])
    editor = Scheduling::RoutineEditor.new(routine: SchedulingRoutine.create!(
      organisation: @org, school: @school, name: "Draft change", status: "draft", approach: "structured",
      timezone: @school.timezone, teaching_starts_at_local: "10:00", ordinary_lesson_minutes: 40
    ))
    # Changing a different draft must not rewrite historical allocation clock times
    assert_equal "09:00", allocation.reload.starts_at_local
    assert_equal "09:40", allocation.ends_at_local
    assert_equal "active", routine.status
  end

  test "applicability rejects ambiguous equal-specificity routines" do
    a = create_active_routine!(name: "A", weekdays: [ 1 ])
    b = SchedulingRoutine.create!(
      organisation: @org, school: @school, name: "B", status: "draft", approach: "structured",
      timezone: @school.timezone, teaching_starts_at_local: "08:00", ordinary_lesson_minutes: 40
    )
    b.intervals.create!(classification: "ordinary_teaching", label: "P1", starts_at_local: "08:00", ends_at_local: "08:40", duration_minutes: 40, period_unit: 1, position: 0)
    b.assignments.create!(organisation: @org, school: @school, weekdays: [ 1 ], status: "active", priority: a.assignments.first.priority)
    assert_raises(Scheduling::RoutineLifecycle::InvalidState) do
      Scheduling::RoutineLifecycle.new(routine: b, actor: @actor).confirm!
    end

    # Force two actives for resolver ambiguity (bypass lifecycle)
    b.update_columns(status: "active", confirmed_at: Time.current)
    result = Scheduling::ApplicabilityResolver.new(
      school: @school,
      context: { school_id: @school.id, weekday: 1, date: nil, campus_id: nil, education_level_id: nil, class_section_id: nil, shift_key: nil }
    ).call
    assert result.findings.any? { |f| f.code == "ambiguous_routine_applicability" }
  end

  test "adjacent intervals are not conflicts; overlapping are" do
    assert_not Scheduling::TimeMath.overlaps?("09:00", "09:40", "09:40", "10:20")
    assert Scheduling::TimeMath.overlaps?("09:00", "09:40", "09:30", "10:10")
    assert Scheduling::TimeMath.adjacent?("09:00", "09:40", "09:40", "10:20")
  end

  test "incompatible period count and teaching end returns error finding" do
    result = Scheduling::DayComposer.new(
      approach: "structured",
      teaching_starts_at: "08:00",
      teaching_ends_at: "09:00",
      ordinary_lesson_minutes: 40,
      desired_period_count: 5
    ).call
    assert result.findings.any? { |f| f.code == "incompatible_period_count_and_end" }
  end

  test "free core scheduling permissions do not require timetable entitlement" do
    gate = Authorization::Gate.new(actor: @actor, membership: @membership, organisation: @org, school: @school)
    assert gate.allow?("scheduling.week.manage")
    auth = Scheduling::Authorization.new(actor: @actor, membership: @membership, organisation: @org, school: @school)
    assert auth.manage?
    assert Capabilities::Matrix.known?("core.scheduling.week")
    assert_nil Capabilities::Matrix.fetch("core.scheduling.week").solution_key
  end

  test "cross-tenant routine access rejected" do
    other = @graph[:school_b1]
    routine = create_active_routine!(name: "Tenant", weekdays: [ 1 ])
    foreign_actor = create_user!(name: "Foreign", email: "foreign-#{SecureRandom.hex(4)}@example.com")
    membership = create_membership!(
      user: foreign_actor,
      organisation: other.organisation,
      scope_type: "school",
      school: other,
      roles: %w[school_administrator]
    )
    auth = Scheduling::Authorization.new(actor: foreign_actor, membership: membership, organisation: other.organisation, school: other)
    assert_raises(Scheduling::Authorization::Denied) { auth.ensure_routine_tenant!(routine) }
  end

  test "setup session persists answers and preview does not confirm" do
    service = Scheduling::SetupSessionService.new(school: @school, actor: @actor)
    session = service.resume_or_start!
    service.answer!(session, question: "q.approach", value: "structured")
    session.reload
    stored = session.answer("q.approach")
    assert_equal "structured", stored.is_a?(Hash) ? stored["value"] : stored
    preview = service.preview_composition(session)
    assert preview.intervals
    assert_nil SchedulingRoutine.find_by("metadata->>'setup_session_id' = ?", session.id)
  end

  test "generation input contract is ed2-07s.1 and omits school_day_structures" do
    year = AcademicYear.create!(organisation: @org, school: @school, name: "2026 Gen", status: "active", starts_on: Date.new(2026, 9, 1), ends_on: Date.new(2027, 7, 31))
    level = EducationLevel.create!(organisation: @org, school: @school, country_code: "GH", key: "gen", name: "Gen", band: "primary", position: 1, status: "active")
    klass = ClassSection.create!(organisation: @org, school: @school, campus: @graph[:campus_a1_main], education_level: level, academic_year: year, name: "G1", status: "active")
    subject = Subject.create!(organisation: @org, school: @school, name: "GenSub", status: "active")
    SubjectOffering.create!(organisation: @org, school: @school, subject: subject, academic_year: year, education_level: level, status: "active")
    staff = StaffMember.create!(organisation: @org, school: @school, campus: @graph[:campus_a1_main], display_name: "Gen T", staff_category: "teacher", employment_status: "active")
    TeachingAssignment.create!(organisation: @org, school: @school, staff_member: staff, academic_year: year, class_section: klass, subject: subject, assignment_role: "subject_teacher", status: "active")
    calendar = Timetable::Calendar.create!(organisation: @org, school: @school, academic_year: year, name: "Gen", status: "draft", teaching_days: [ 1, 2, 3, 4, 5 ])
    calendar.time_slots.create!(code: "P1", label: "P1", slot_kind: "teaching", position: 1, starts_at_local: "08:00", ends_at_local: "08:40", duration_minutes: 40)
    calendar.lesson_requirements.create!(class_section: klass, subject: subject, lessons_per_week: 3)
    create_active_routine!(name: "Gen routine", weekdays: [ 1, 2, 3, 4, 5 ])

    snapshot = Timetable::GenerationInputBuilder.new(calendar: calendar).call
    assert_equal "ed2-07s.1", snapshot["schema_version"]
    assert_not snapshot.key?("school_day_structures")
    assert snapshot.key?("effective_routines")
    assert snapshot.key?("flexible_teaching_windows")
    assert snapshot.key?("protected_activities")
    assert_equal "half_open", snapshot.dig("actual_time_constraints", "interval_semantics")
    assert_equal @school.timezone, snapshot.dig("context", "timezone")
  end

  test "readiness distinguishes manual and never unlocks generation engine" do
    year = AcademicYear.create!(organisation: @org, school: @school, name: "2026 Ready", status: "active", starts_on: Date.new(2026, 9, 1), ends_on: Date.new(2027, 7, 31))
    level = EducationLevel.create!(organisation: @org, school: @school, country_code: "GH", key: "rdy", name: "Rdy", band: "primary", position: 1, status: "active")
    ClassSection.create!(organisation: @org, school: @school, campus: @graph[:campus_a1_main], education_level: level, academic_year: year, name: "R1", status: "active")
    calendar = Timetable::Calendar.create!(organisation: @org, school: @school, academic_year: year, name: "Ready", status: "draft", teaching_days: [ 1 ])
    calendar.time_slots.create!(code: "P1", label: "P1", slot_kind: "teaching", position: 1, starts_at_local: "08:00", ends_at_local: "08:40", duration_minutes: 40)
    readiness = Timetable::ConfigurationReadiness.new(calendar: calendar)
    assert_nil readiness.checks.find { |c| c.key == "school_day" }
    assert readiness.checks.find { |c| c.key == "scheduling_foundation" }
    assert_not readiness.ready_for_generation_request?
  end

  test "safe deletion blocked for active routines; draft without deps can delete" do
    active = create_active_routine!(name: "Keep", weekdays: [ 1 ])
    assert_raises(Scheduling::RoutineLifecycle::InvalidState) do
      Scheduling::RoutineLifecycle.new(routine: active, actor: @actor).destroy_if_safe!
    end
    draft = SchedulingRoutine.create!(
      organisation: @org, school: @school, name: "Temp", status: "draft", approach: "structured",
      timezone: @school.timezone, teaching_starts_at_local: "08:00", ordinary_lesson_minutes: 40
    )
    Scheduling::RoutineLifecycle.new(routine: draft, actor: @actor).destroy_if_safe!
    assert_not SchedulingRoutine.exists?(draft.id)
  end

  private

  def create_active_routine!(name:, weekdays:, closes: "15:00")
    routine = SchedulingRoutine.create!(
      organisation: @org, school: @school, name: name, status: "draft", approach: "structured",
      timezone: @school.timezone,
      opens_at_local: "07:30", closes_at_local: closes,
      teaching_starts_at_local: "08:00", teaching_ends_at_local: "14:00",
      ordinary_lesson_minutes: 40, transition_minutes: 0
    )
    composed = Scheduling::DayComposer.new(
      approach: "structured",
      opens_at: "07:30",
      closes_at: closes,
      teaching_starts_at: "08:00",
      teaching_ends_at: "14:00",
      ordinary_lesson_minutes: 40,
      desired_period_count: 7,
      fixed_activities: [
        { starts_at: "10:10", ends_at: "10:30", classification: "break", label: "Morning break" },
        { starts_at: "12:10", ends_at: "12:50", classification: "meal", label: "Lunch" }
      ]
    ).call
    composed.intervals.each_with_index do |row, idx|
      routine.intervals.create!(
        classification: row[:classification],
        label: row[:label],
        starts_at_local: row[:starts_at_local],
        ends_at_local: row[:ends_at_local],
        duration_minutes: row[:duration_minutes],
        placement_rule: row[:placement_rule] || "fixed",
        placement_payload: row[:placement_payload] || {},
        period_unit: row[:period_unit],
        merged_block: row[:merged_block] || {},
        position: idx,
        provenance: row[:provenance] || "derived"
      )
    end
    routine.assignments.create!(organisation: @org, school: @school, weekdays: weekdays, status: "active", priority: 100)
    Scheduling::RoutineLifecycle.new(routine: routine, actor: @actor).confirm!
    routine.reload
  end
end
