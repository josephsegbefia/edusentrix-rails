# frozen_string_literal: true

module Timetable
  # Validates scheduling configuration integrity before snapshot / generation.
  class ConfigurationValidator
    Issue = Data.define(:code, :severity, :message, :context)

    def initialize(calendar:)
      @calendar = calendar
    end

    def call
      issues = []
      issues.concat(validate_teaching_days)
      issues.concat(validate_time_slots)
      issues.concat(validate_lesson_requirements)
      issues.concat(validate_availability)
      Result.new(ok: issues.none? { |i| i.severity == :error }, issues: issues)
    end

    Result = Data.define(:ok, :issues)

    private

    def validate_teaching_days
      days = Array(@calendar.teaching_days).map(&:to_i)
      return [ issue("teaching_days_missing", :error, "Select at least one teaching day") ] if days.empty?
      return [ issue("teaching_days_invalid", :error, "Teaching days must be 0–6 (Sunday–Saturday)") ] unless days.all? { |d| d.between?(0, 6) }
      return [ issue("teaching_days_duplicate", :error, "Duplicate teaching days are not allowed") ] if days.uniq.size != days.size

      []
    end

    def validate_time_slots
      slots = @calendar.time_slots.order(:position, :starts_at_local).to_a
      return [ issue("periods_missing", :error, "Add at least one teaching period") ] if slots.none?(&:teaching?)

      issues = []
      slots.each do |slot|
        if slot.duration_minutes.to_i <= 0
          issues << issue("period_duration", :error, "#{slot.label}: duration must be positive", slot_id: slot.id)
        end
        start_m = minutes(slot.starts_at_local)
        end_m = minutes(slot.ends_at_local)
        if end_m <= start_m
          issues << issue("period_range", :error, "#{slot.label}: end must be after start", slot_id: slot.id)
        end
      end

      teaching = slots.select(&:teaching?)
      teaching.combination(2).each do |a, b|
        next unless overlap?(a, b)

        issues << issue("period_overlap", :error, "Teaching periods overlap: #{a.label} and #{b.label}")
      end

      issues
    end

    def validate_lesson_requirements
      reqs = @calendar.lesson_requirements.includes(:class_section, :subject)
      issues = []
      teaching_minutes = @calendar.time_slots.select(&:teaching?).sum(&:duration_minutes) * Array(@calendar.teaching_days).size

      reqs.group_by(&:class_section_id).each do |class_id, class_reqs|
        klass = class_reqs.first.class_section
        needed = class_reqs.sum { |r| (r.lesson_duration_minutes.presence || default_lesson_minutes) * r.lessons_per_week }
        if teaching_minutes.positive? && needed > teaching_minutes
          issues << issue(
            "capacity_exceeded",
            :warning,
            "#{klass&.name || class_id}: required lesson minutes (#{needed}) exceed weekly teaching capacity (#{teaching_minutes}). Not proof of infeasibility — solver will decide."
          )
        end

        class_reqs.each do |req|
          if req.lessons_per_week.to_i <= 0
            issues << issue("lesson_frequency", :error, "#{req.subject&.name}: lessons per week must be positive")
          end
          assignments = TeachingAssignment.active.where(
            school_id: @calendar.school_id,
            academic_year_id: @calendar.academic_year_id,
            class_section_id: req.class_section_id,
            subject_id: req.subject_id
          )
          if assignments.none? && req.preferred_staff_member_id.blank?
            issues << issue(
              "missing_teacher",
              :warning,
              "#{klass&.name}: #{req.subject&.name} has required lessons but no eligible teaching assignment"
            )
          end
        end
      end

      issues
    end

    def validate_availability
      issues = []
      @calendar.teacher_availabilities.find_each do |row|
        start_m = minutes(row.starts_at_local)
        end_m = minutes(row.ends_at_local)
        if end_m <= start_m
          issues << issue("availability_range", :error, "Availability end must be after start for staff #{row.staff_member_id}")
        end
      end
      issues
    end

    def default_lesson_minutes
      @calendar.time_slots.where(slot_kind: "teaching").minimum(:duration_minutes) || 40
    end

    def overlap?(a, b)
      minutes(a.starts_at_local) < minutes(b.ends_at_local) && minutes(b.starts_at_local) < minutes(a.ends_at_local)
    end

    def minutes(hhmm)
      h, m = hhmm.to_s.split(":").map(&:to_i)
      h * 60 + m
    end

    def issue(code, severity, message, **context)
      Issue.new(code: code, severity: severity, message: message, context: context)
    end
  end
end
