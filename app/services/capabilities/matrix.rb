# frozen_string_literal: true

module Capabilities
  # Documented, testable capability matrix for Core + 12 solutions.
  # Commercial packaging remains ED2-06 — this matrix does not invent quotas.
  module Matrix
    Entry = Data.define(
      :key, :label, :domain, :solution_key, :permission,
      :sensitivity, :readiness_check, :notes
    )

    ENTRIES = [
      Entry.new("core.students.manage", "Manage students", "core", nil, "people.students.manage", "standard", nil, "Basic shared student records"),
      Entry.new("core.students.import", "Import students", "core", nil, "imports.run", "sensitive", nil, "Bulk import after preview"),
      Entry.new("core.students.export", "Export students", "core", nil, "exports.run", "sensitive", nil, "Scoped directory export"),
      Entry.new("core.staff.manage", "Manage staff", "core", nil, "people.staff.manage", "standard", nil, "Basic staff records without Workforce"),
      Entry.new("core.guardians.manage", "Manage guardians", "core", nil, "people.guardians.manage", "standard", nil, "Relationship fields stay explicit"),
      Entry.new("core.academic_structure.manage", "Academic structure", "core", nil, "academics.structure.manage", "standard", :active_academic_year, "Years, levels, classes, subjects"),
      Entry.new("core.classes.ready", "Current-year classes", "core", nil, "academics.structure.manage", "standard", :current_year_classes, "Classes for active year"),
      Entry.new("core.offerings.ready", "Current-year offerings", "core", nil, "academics.structure.manage", "standard", :current_year_offerings, "Offerings for active year"),
      Entry.new("core.communications.history", "Communications history", "core", nil, "communications.history.read", "standard", nil, "Institutional delivery history"),
      Entry.new("core.communications.preferences", "Communications preferences", "core", nil, "communications.preferences.manage", "standard", nil, "Institutional preference defaults"),
      Entry.new("core.teaching.assignments", "Teaching assignments", "core", nil, "teaching.assignments.read", "standard", nil, "Own linked staff assignments — ED2-07P"),
      Entry.new("core.teaching.roster", "Assigned class roster", "core", nil, "teaching.roster.read", "standard", nil, "Students in assigned classes only — ED2-07P"),
      Entry.new("core.family.children", "Linked children", "core", nil, "family.children.read", "sensitive", nil, "Verified portal_access_authorized only — product onboarding blocked"),
      Entry.new("core.scheduling.week", "School week", "core", nil, "scheduling.week.manage", "standard", nil, "Free Core operating arrangements and named routines — ED2-07S"),

      Entry.new("timetable.configure", "Timetable configuration", "timetable", "timetable", "timetable.configure", "standard", :current_year_classes, "ED2-07B config workspace — students not required"),
      Entry.new("timetable.operate", "Timetable operations", "timetable", "timetable", "timetable.draft.manage", "standard", :current_year_classes, "Needs periods, classes, subjects, teachers"),
      Entry.new("timetable.generate", "Timetable generation", "timetable", "timetable", "timetable.generate", "standard", :current_year_classes, "ED2-07C — not operational; snapshot inputs only"),

      Entry.new("finance.operate", "Finance operations", "finance", "finance", "finance.invoices.manage", "sensitive", :active_students, "Needs students/payers + future accounts"),
      Entry.new("academics.operate", "Academics assessment", "academics", "academics", "academics.marks.enter", "standard", :current_year_offerings, "Needs enrolments, periods, subjects"),
      Entry.new("connect.operate", "Connect messaging", "connect", "connect", "connect.send", "sensitive", :connect_contacts, "Needs authorized contacts"),
      Entry.new("admissions.operate", "Admissions", "admissions", "admissions", "admissions.review", "standard", nil, "Applicants become students on enroll"),
      Entry.new("attendance.operate", "Attendance", "attendance", "attendance", "attendance.mark", "standard", :attendance_groups, "Needs students, staff and class groups"),
      Entry.new("teaching.operate", "Teaching", "teaching", "teaching", "academics.structure.manage", "standard", :current_year_offerings, "Planned — schemes/coverage"),
      Entry.new("workforce.operate", "Workforce advanced", "workforce", "workforce", "people.staff.manage", "standard", :active_staff, "Advanced ops beyond Core staff"),
      Entry.new("library.operate", "Library", "library", "library", "people.students.manage", "standard", :active_students, "Borrowers from shared records"),
      Entry.new("commerce.operate", "Commerce", "commerce", "commerce", "school.settings.manage", "standard", nil, "Institutional catalogue"),
      Entry.new("learn.operate", "Learn", "learn", "learn", nil, "standard", nil, "Institutional + independent learners"),
      Entry.new("intelligence.operate", "Intelligence", "intelligence", "intelligence", nil, "sensitive", nil, "Never a Core prerequisite")
    ].freeze

    INDEX = ENTRIES.index_by(&:key).freeze

    module_function

    def all
      ENTRIES
    end

    def fetch(key)
      INDEX.fetch(key.to_s) { raise KeyError, "Unknown capability: #{key}" }
    end

    def known?(key)
      INDEX.key?(key.to_s)
    end

    def for_solution(solution_key)
      ENTRIES.select { |entry| entry.solution_key == solution_key.to_s }
    end
  end
end
