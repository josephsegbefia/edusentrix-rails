# frozen_string_literal: true

module Timetable
  # Immutable generation-input snapshot contract (ED2-07S-02).
  # New snapshots use ed2-07s.1. Historical versions remain readable and immutable.
  # Both future Ruby and CP-SAT engines must consume equivalent authoritative inputs.
  class GenerationInputBuilder
    SCHEMA_VERSION = "ed2-07s.1"
    COMPATIBLE_WITH = %w[ed2-07b.1 ed2-07bp.1 ed2-07bp.2 ed2-07b.3 ed2-07s.1].freeze
    LEGACY_SCHEMA_VERSIONS = %w[ed2-07b.1 ed2-07bp.1 ed2-07bp.2 ed2-07b.3].freeze

    def initialize(calendar:, correlation_id: nil)
      @calendar = calendar
      @correlation_id = correlation_id.presence || SecureRandom.uuid
    end

    def call
      validation = ConfigurationValidator.new(calendar: @calendar).call
      readiness = ConfigurationReadiness.new(calendar: @calendar)

      {
        "schema_version" => SCHEMA_VERSION,
        "correlation_id" => @correlation_id,
        "built_at" => Time.current.iso8601,
        "calendar_id" => @calendar.id,
        "calendar_revision" => calendar_revision,
        "context" => context_payload,
        "teaching_days" => Array(@calendar.teaching_days).map(&:to_i),
        "effective_routines" => effective_routines_payload,
        "structured_teaching_intervals" => structured_teaching_intervals,
        "flexible_teaching_windows" => flexible_teaching_windows,
        "protected_activities" => protected_activities_payload,
        "structural_double_periods" => structural_double_periods_payload,
        "required_transitions" => required_transitions_payload,
        "teaching_intervals" => teaching_intervals, # legacy alias for structured catalogue slots
        "classes" => classes_payload,
        "effective_subjects" => effective_subjects_payload,
        "lesson_requirements" => lesson_requirements_payload,
        "eligible_teachers" => eligible_teachers_payload,
        "teacher_availability" => availability_payload,
        "room_availability" => room_availability_payload,
        "facilities" => facilities_payload,
        "fixed_allocations" => fixed_allocations_payload,
        "actual_time_constraints" => actual_time_constraints_payload,
        "hard_constraints" => Constraints::Registry.hard.map { |r| constraint_payload(r) },
        "soft_constraints" => soft_constraints_payload,
        "constraint_priorities" => soft_priorities,
        "validation" => {
          "ok" => validation.ok,
          "issues" => validation.issues.map { |i| { "code" => i.code, "severity" => i.severity.to_s, "message" => i.message } }
        },
        "readiness" => readiness.summary
      }
    end

    def persist_snapshot!(actor: nil)
      readiness = ConfigurationReadiness.new(calendar: @calendar)
      raise ArgumentError, "configuration is not ready for snapshot" unless readiness.ready_for_snapshot?

      snapshot = call
      raise ArgumentError, "configuration has unresolved validation errors" unless snapshot.dig("validation", "ok")
      version_number = (@calendar.versions.maximum(:version_number) || 0) + 1
      @calendar.versions.create!(
        organisation_id: @calendar.organisation_id,
        school_id: @calendar.school_id,
        version_number: version_number,
        status: "validated",
        source: "configuration_snapshot",
        input_snapshot: snapshot,
        quality_scores: { "configuration_only" => true, "actor_id" => actor&.id, "schema_version" => SCHEMA_VERSION }
      )
    end

    private

    def calendar_revision
      Digest::SHA256.hexdigest([
        @calendar.id,
        @calendar.updated_at.to_i,
        @calendar.time_slots.maximum(:updated_at).to_i,
        @calendar.lesson_requirements.maximum(:updated_at).to_i,
        @calendar.teacher_availabilities.maximum(:updated_at).to_i,
        SchedulingRoutine.for_school(@calendar.school).maximum(:updated_at).to_i
      ].join(":"))
    end

    def context_payload
      tz = @calendar.school.timezone.presence
      payload = {
        "organisation_id" => @calendar.organisation_id,
        "school_id" => @calendar.school_id,
        "campus_id" => @calendar.campus_id,
        "academic_year_id" => @calendar.academic_year_id,
        "academic_period_id" => @calendar.academic_period_id
      }
      if tz
        payload["timezone"] = tz
      else
        payload["timezone"] = nil
        payload["timezone_missing"] = true
      end
      payload
    end

    def active_routines
      @active_routines ||= SchedulingRoutine.active.for_school(@calendar.school).includes(:intervals, :assignments).to_a
    end

    def effective_routines_payload
      active_routines.map do |routine|
        {
          "id" => routine.id,
          "name" => routine.name,
          "approach" => routine.approach,
          "timezone" => routine.timezone,
          "ordinary_lesson_minutes" => routine.ordinary_lesson_minutes,
          "transition_minutes" => routine.transition_minutes,
          "teaching_starts_at_local" => routine.teaching_starts_at_local,
          "teaching_ends_at_local" => routine.teaching_ends_at_local,
          "assignments" => routine.assignments.active.map { |a|
            {
              "id" => a.id,
              "weekdays" => Array(a.weekdays).map(&:to_i),
              "campus_id" => a.campus_id,
              "education_level_id" => a.education_level_id,
              "class_section_id" => a.class_section_id,
              "shift_key" => a.shift_key,
              "effective_from" => a.effective_from,
              "effective_to" => a.effective_to,
              "priority" => a.priority
            }
          }
        }
      end
    end

    def structured_teaching_intervals
      from_routines = active_routines.flat_map do |routine|
        routine.intervals.ordered.select { |i| i.classification == "ordinary_teaching" }.map do |interval|
          interval_payload(interval, routine_id: routine.id)
        end
      end
      from_slots = @calendar.time_slots.order(:position).select(&:teaching?).map do |slot|
        {
          "id" => slot.id,
          "source" => "time_slot",
          "code" => slot.code,
          "label" => slot.label,
          "starts_at_local" => slot.starts_at_local,
          "ends_at_local" => slot.ends_at_local,
          "duration_minutes" => slot.duration_minutes,
          "weekdays" => Array(slot.weekdays).map(&:to_i),
          "period_unit" => slot.position
        }
      end
      from_routines + from_slots
    end

    def flexible_teaching_windows
      active_routines.flat_map do |routine|
        routine.intervals.ordered.select { |i| i.classification == "flexible_teaching" }.map do |interval|
          interval_payload(interval, routine_id: routine.id).merge(
            "variable_lesson_durations" => Array(interval.metadata["preferred_durations"] || routine.metadata["preferred_durations"])
          )
        end
      end
    end

    def protected_activities_payload
      active_routines.flat_map do |routine|
        routine.intervals.ordered.select(&:protected?).map do |interval|
          interval_payload(interval, routine_id: routine.id)
        end
      end
    end

    # Historical Core routines may still carry merged_block metadata. New Core drafts
    # no longer create structural doubles — Timetable owns extended subject lessons.
    def structural_double_periods_payload
      active_routines.flat_map do |routine|
        routine.intervals.ordered.select { |i| i.merged_block.is_a?(Hash) && i.merged_block["combined"] }.map do |interval|
          interval_payload(interval, routine_id: routine.id).merge(
            "ordinary_units" => Array(interval.merged_block["ordinary_units"]),
            "instructional_minutes" => interval.merged_block["instructional_minutes"]
          )
        end
      end
    end

    def required_transitions_payload
      active_routines.flat_map do |routine|
        rows = routine.intervals.ordered.select { |i| i.classification == "transition" }.map do |interval|
          interval_payload(interval, routine_id: routine.id)
        end
        if rows.empty? && routine.transition_minutes.to_i.positive?
          rows << {
            "routine_id" => routine.id,
            "minutes" => routine.transition_minutes,
            "policy" => "between_ordinary_periods"
          }
        end
        rows
      end
    end

    def interval_payload(interval, routine_id:)
      {
        "id" => interval.id,
        "routine_id" => routine_id,
        "classification" => interval.classification,
        "label" => interval.label,
        "starts_at_local" => interval.starts_at_local,
        "ends_at_local" => interval.ends_at_local,
        "duration_minutes" => interval.duration_minutes,
        "placement_rule" => interval.placement_rule,
        "period_unit" => interval.period_unit,
        "merged_block" => interval.merged_block,
        "provenance" => interval.provenance
      }
    end

    def teaching_intervals
      @calendar.time_slots.order(:position).map do |slot|
        {
          "id" => slot.id,
          "code" => slot.code,
          "label" => slot.label,
          "kind" => slot.slot_kind,
          "position" => slot.position,
          "starts_at_local" => slot.starts_at_local,
          "ends_at_local" => slot.ends_at_local,
          "duration_minutes" => slot.duration_minutes,
          "weekdays" => Array(slot.weekdays).map(&:to_i),
          "source" => slot.source
        }
      end
    end

    def classes_payload
      ClassSection.active.where(school_id: @calendar.school_id, academic_year_id: @calendar.academic_year_id).map do |klass|
        {
          "id" => klass.id,
          "name" => klass.name,
          "campus_id" => klass.campus_id,
          "education_level_id" => klass.education_level_id,
          "declared_size" => klass.capacity
        }
      end
    end

    def effective_subjects_payload
      ClassSection.active.where(school_id: @calendar.school_id, academic_year_id: @calendar.academic_year_id).flat_map do |klass|
        offerings = Academics::EffectiveSubjectOfferings.new(
          school: @calendar.school,
          academic_year: @calendar.academic_year,
          class_section: klass
        )
        offerings.subject_ids.map do |subject_id|
          { "class_section_id" => klass.id, "subject_id" => subject_id }
        end
      end.uniq
    end

    def lesson_requirements_payload
      @calendar.lesson_requirements.map do |req|
        {
          "id" => req.id,
          "class_section_id" => req.class_section_id,
          "subject_id" => req.subject_id,
          "lessons_per_week" => req.lessons_per_week,
          "lesson_duration_minutes" => req.lesson_duration_minutes,
          "preferred_staff_member_id" => req.preferred_staff_member_id,
          "mandatory" => req.metadata.fetch("mandatory", true),
          "preferences" => req.metadata["preferences"] || {},
          "variable_duration_allowed" => req.metadata.fetch("variable_duration_allowed", false)
        }
      end
    end

    def eligible_teachers_payload
      TeachingAssignment.active.where(school_id: @calendar.school_id, academic_year_id: @calendar.academic_year_id).map do |ta|
        {
          "staff_member_id" => ta.staff_member_id,
          "class_section_id" => ta.class_section_id,
          "subject_id" => ta.subject_id,
          "assignment_role" => ta.assignment_role
        }
      end
    end

    def availability_payload
      @calendar.teacher_availabilities.map do |row|
        {
          "staff_member_id" => row.staff_member_id,
          "day_of_week" => row.day_of_week,
          "starts_at_local" => row.starts_at_local,
          "ends_at_local" => row.ends_at_local,
          "available" => row.available,
          "hard" => row.metadata.fetch("hard", !row.available)
        }
      end
    end

    def room_availability_payload
      Array(@calendar.metadata["room_unavailability"]).map do |row|
        row.slice("room_id", "day_of_week", "starts_at_local", "ends_at_local", "available", "hard")
      end
    end

    def facilities_payload
      Timetable::Room.where(school_id: @calendar.school_id, status: "active").map do |room|
        {
          "id" => room.id,
          "code" => room.code,
          "name" => room.name,
          "campus_id" => room.campus_id,
          "capacity" => room.capacity,
          "facility_type" => room.metadata["facility_type"] || "classroom"
        }
      end
    end

    def fixed_allocations_payload
      Array(@calendar.metadata["fixed_activities"]).map do |fixed|
        fixed.slice(
          "code", "label", "day_of_week", "time_slot_id", "class_section_id",
          "staff_member_id", "room_id", "starts_at_local", "ends_at_local"
        )
      end
    end

    def actual_time_constraints_payload
      {
        "interval_semantics" => "half_open",
        "weekday_convention" => "0_sunday_through_6_saturday",
        "cross_midnight_policy" => "rejected_unless_explicitly_flagged",
        "adjacent_not_overlapping" => true
      }
    end

    def soft_constraints_payload
      rules = ConstraintRule.where(school_id: @calendar.school_id, calendar_id: [ nil, @calendar.id ], severity: "soft", status: "active")
      if rules.exists?
        rules.map { |r| { "code" => r.code, "parameters" => r.parameters, "enabled" => true } }
      else
        Constraints::Registry.soft.select(&:default_enabled).map { |r| constraint_payload(r).merge("enabled" => true) }
      end
    end

    def soft_priorities
      soft_constraints_payload.each_with_index.to_h { |c, idx| [ c["code"], c.dig("parameters", "weight") || (100 - idx) ] }
    end

    def constraint_payload(rule)
      { "code" => rule.code, "severity" => rule.severity, "name" => rule.name }
    end
  end
end
