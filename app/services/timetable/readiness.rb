# frozen_string_literal: true

module Timetable
  # Minimum scheduling prerequisites for a Timetable-only school.
  # Student imports are NOT required to generate class timetables.
  class Readiness
    Check = Data.define(:key, :label, :ready, :required, :detail)

    def initialize(school:, academic_year: nil)
      @school = school
      @organisation = school.organisation
      @academic_year = academic_year || AcademicYear.where(school_id: school.id, status: "active").order(created_at: :desc).first
    end

    def checks
      [
        Check.new("academic_year", "Active academic year", @academic_year.present?, true, @academic_year&.name || "Missing"),
        Check.new("classes", "Class sections", class_count.positive?, true, "#{class_count} classes"),
        Check.new("subjects", "Subject catalogue / offerings", subject_ready?, true, subject_detail),
        Check.new("staff", "Staff members", staff_count.positive?, true, "#{staff_count} staff"),
        Check.new("teaching_assignments", "Teaching assignments", assignment_count.positive?, false, "#{assignment_count} assignments"),
        Check.new("students", "Student records", true, false, "Not required for class timetable generation"),
        Check.new("calendar", "Timetable calendar / periods", calendar_ready?, false, calendar_detail),
        Check.new("entitlement", "Timetable entitlement", entitled?, true, entitled? ? "Entitled" : "Not entitled — solution remains planned until acceptance"),
        Check.new("implementation", "Timetable implementation", implemented?, true, implemented? ? "Implemented" : "Foundation only — not operational")
      ]
    end

    def ready_for_configuration?
      checks.select(&:required).all? do |check|
        next true if %w[entitlement implementation].include?(check.key) # configuration scaffolding may proceed in foundation
        check.ready
      end
    end

    def ready_for_generation?
      false # generation engine is a subsequent checkpoint
    end

    private

    def class_count
      @class_count ||= ClassSection.where(school_id: @school.id).count
    end

    def staff_count
      @staff_count ||= StaffMember.where(school_id: @school.id).count
    end

    def assignment_count
      return 0 unless @academic_year

      TeachingAssignment.where(school_id: @school.id, academic_year_id: @academic_year.id).count
    rescue StandardError
      0
    end

    def subject_ready?
      return false unless @academic_year

      SubjectOffering.active.where(school_id: @school.id, academic_year_id: @academic_year.id).exists? ||
        Subject.where(school_id: @school.id).exists?
    end

    def subject_detail
      return "No active year" unless @academic_year

      offerings = SubjectOffering.active.where(school_id: @school.id, academic_year_id: @academic_year.id).count
      "#{offerings} active offerings"
    end

    def calendar_ready?
      Timetable::Calendar.where(school_id: @school.id).exists?
    rescue StandardError
      false
    end

    def calendar_detail
      "#{Timetable::Calendar.where(school_id: @school.id).count} calendars"
    rescue StandardError
      "No calendars yet"
    end

    def entitled?
      Entitlements::Gate.enabled?("timetable", organisation: @organisation, school: @school)
    end

    def implemented?
      Solutions::Catalogue.implemented?("timetable")
    end
  end
end
