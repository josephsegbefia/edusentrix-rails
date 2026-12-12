# frozen_string_literal: true

module Timetable
  # Scheduling configuration readiness (ED2-07S-02).
  # Distinguishes manual placement, generation-input snapshot, and publication.
  # Does NOT claim solver feasibility — that belongs to ED2-07C.
  class ConfigurationReadiness
    Check = Data.define(:key, :label, :status, :required, :detail)
    # status: ready | missing | invalid | contradictory | optional

    def initialize(calendar:)
      @calendar = calendar
      @school = calendar.school
      @year = calendar.academic_year
      @organisation = calendar.organisation
    end

    def checks
      [
        academic_check,
        classes_check,
        offerings_check,
        scheduling_foundation_check,
        periods_check,
        teaching_days_check,
        requirements_check,
        assignments_check,
        availability_check,
        facilities_check,
        constraints_check,
        students_check
      ]
    end

    def status
      statuses = checks.select(&:required).map(&:status)
      return :invalid if statuses.include?(:invalid) || statuses.include?(:contradictory)
      return :missing if statuses.include?(:missing)

      :ready
    end

    def ready_for_manual_scheduling?
      manual_required_ready?
    end

    def ready_for_snapshot?
      status == :ready
    end

    def ready_for_generation_request?
      # Generation engine not implemented — never unlock solver execution here.
      false
    end

    def ready_for_publication?
      return false unless ready_for_manual_scheduling?

      published_candidate = @calendar.versions.where(status: %w[draft validated]).order(version_number: :desc).first
      return false unless published_candidate

      ConflictDetector.new(version: published_candidate).call.hard_count.zero?
    end

    def summary
      {
        status: status,
        ready_for_manual_scheduling: ready_for_manual_scheduling?,
        ready_for_snapshot: ready_for_snapshot?,
        ready_for_generation: ready_for_generation_request?,
        ready_for_publication: ready_for_publication?,
        checks: checks.map { |c| { key: c.key, label: c.label, status: c.status, required: c.required, detail: c.detail } }
      }
    end

    private

    def approach_profile
      routines = SchedulingRoutine.active.for_school(@school).to_a
      approaches = routines.map(&:approach).uniq
      {
        routines: routines,
        approaches: approaches,
        structured: approaches.include?("structured") || approaches.include?("mixed_segment"),
        flexible_only: approaches.any? && approaches.all? { |a| a == "flexible" },
        mixed: approaches.include?("mixed_segment") || (approaches.include?("structured") && approaches.include?("flexible")),
        any: routines.any?
      }
    end

    def manual_required_ready?
      profile = approach_profile
      return false if @year.blank?
      return false if ClassSection.active.where(school_id: @school.id, academic_year_id: @year.id).none?

      if profile[:flexible_only]
        return teaching_window_coverage?(profile[:routines])
      end

      # Structured / mixed / unset: need teaching periods OR active structured routine intervals
      teaching_slots = @calendar.time_slots.select(&:teaching?)
      return true if teaching_slots.any?
      return true if profile[:structured] && profile[:routines].any? { |r| r.intervals.teaching.exists? }

      false
    end

    def teaching_window_coverage?(routines)
      routines.any? { |r| r.intervals.where(classification: "flexible_teaching").exists? }
    end

    def academic_check
      if @year.blank?
        check("academic_year", "Academic year", :missing, true, "Calendar must reference an academic year")
      elsif @year.school_id != @school.id
        check("academic_year", "Academic year", :invalid, true, "Academic year is outside this school")
      else
        check("academic_year", "Academic year", :ready, true, @year.name)
      end
    end

    def classes_check
      count = ClassSection.active.where(school_id: @school.id, academic_year_id: @year&.id).count
      if count.zero?
        check("classes", "Active classes", :missing, true, "Add at least one class for this academic year")
      else
        check("classes", "Active classes", :ready, true, "#{count} classes")
      end
    end

    def offerings_check
      return check("offerings", "Effective subject offerings", :missing, true, "No academic year") if @year.blank?

      offerings = SubjectOffering.active.where(school_id: @school.id, academic_year_id: @year.id).count
      subjects = Subject.active.where(school_id: @school.id).count
      if offerings.zero? && subjects.zero?
        check("offerings", "Effective subject offerings", :missing, true, "No subjects or offerings")
      else
        check("offerings", "Effective subject offerings", :ready, true, "#{offerings} offerings · #{subjects} subjects")
      end
    end

    def scheduling_foundation_check
      profile = approach_profile
      if profile[:any]
        detail = "#{profile[:routines].size} active routine(s): #{profile[:approaches].join(', ')}"
        check("scheduling_foundation", "School week routines", :ready, true, detail)
      else
        # Missing named routines does not block manual structured calendar periods,
        # but generation/snapshot still need teaching availability declared somehow.
        if @calendar.time_slots.none?(&:teaching?)
          check(
            "scheduling_foundation",
            "School week routines",
            :missing,
            true,
            "Configure a School week routine or teaching periods. Missing availability is not unrestricted availability."
          )
        else
          check(
            "scheduling_foundation",
            "School week routines",
            :optional,
            false,
            "Calendar periods present; optional named School week routines not configured"
          )
        end
      end
    end

    def periods_check
      profile = approach_profile
      slots = @calendar.time_slots.to_a
      teaching = slots.select(&:teaching?)

      if profile[:flexible_only]
        if teaching_window_coverage?(profile[:routines])
          check("periods", "Teaching periods", :optional, false, "Flexible scheduling — numbered periods not required")
        else
          check("periods", "Teaching availability", :missing, true, "Flexible routines need teaching windows")
        end
      elsif teaching.empty?
        if profile[:structured] && profile[:routines].any? { |r| r.intervals.teaching.exists? }
          check("periods", "Teaching periods", :ready, false, "Teaching intervals provided by active School week routines")
        else
          check("periods", "Teaching periods", :missing, true, "Configure teaching periods or an active structured School week routine")
        end
      else
        validation = ConfigurationValidator.new(calendar: @calendar).call
        period_errors = validation.issues.select { |i| i.code.start_with?("period") && i.severity == :error }
        if period_errors.any?
          check("periods", "Teaching periods", :invalid, true, period_errors.first.message)
        else
          breaks = slots.count { |s| s.slot_kind == "break" }
          check("periods", "Teaching periods", :ready, true, "#{teaching.size} teaching · #{breaks} breaks")
        end
      end
    end

    def teaching_days_check
      days = Array(@calendar.teaching_days)
      if days.empty?
        check("teaching_days", "Teaching days", :missing, true, "Select active teaching days")
      else
        labels = days.map { |d| Date::DAYNAMES[d.to_i] }.compact
        check("teaching_days", "Teaching days", :ready, true, labels.join(", "))
      end
    end

    def requirements_check
      count = @calendar.lesson_requirements.count
      if count.zero?
        check("requirements", "Lesson requirements", :missing, true, "Configure lessons per week for classes and subjects")
      else
        check("requirements", "Lesson requirements", :ready, true, "#{count} requirements")
      end
    end

    def assignments_check
      missing = @calendar.lesson_requirements.count do |req|
        TeachingAssignment.active.where(
          school_id: @school.id,
          academic_year_id: @year.id,
          class_section_id: req.class_section_id,
          subject_id: req.subject_id
        ).none? && req.preferred_staff_member_id.blank?
      end
      if missing.positive?
        check("assignments", "Teaching assignments", :missing, true, "#{missing} requirements lack an eligible teacher")
      elsif @calendar.lesson_requirements.none?
        check("assignments", "Teaching assignments", :optional, false, "Configure lesson requirements first")
      else
        check("assignments", "Teaching assignments", :ready, true, "Eligible teachers present for configured requirements")
      end
    end

    def availability_check
      count = @calendar.teacher_availabilities.count
      if count.zero?
        check(
          "availability",
          "Teacher availability",
          :optional,
          false,
          "No availability records — not interpreted as unrestricted; configure unavailability where known"
        )
      else
        check("availability", "Teacher availability", :ready, false, "#{count} availability intervals")
      end
    end

    def facilities_check
      count = Timetable::Room.where(school_id: @school.id, status: "active").count
      check("facilities", "Rooms & facilities", :optional, false, count.zero? ? "Optional — not required when room allocation is unused" : "#{count} rooms")
    end

    def constraints_check
      hard = Constraints::Registry.hard.size
      soft = ConstraintRule.where(school_id: @school.id, calendar_id: [ nil, @calendar.id ], severity: "soft", status: "active").count
      check("constraints", "Scheduling constraints", :ready, true, "#{hard} hard integrity rules · #{soft} soft preferences")
    end

    def students_check
      check("students", "Student records", :optional, false, "Not required for class-level timetable generation")
    end

    def check(key, label, status, required, detail)
      Check.new(key: key, label: label, status: status, required: required, detail: detail)
    end
  end
end
