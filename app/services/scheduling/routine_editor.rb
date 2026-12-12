# frozen_string_literal: true

module Scheduling
  # Preview-safe routine edits. Preview never mutates confirmed operational records.
  class RoutineEditor
    class StaleRevision < StandardError; end

    Preview = Data.define(:proposed_intervals, :findings, :invalidated_double_periods, :preserved_fixed)

    def initialize(routine:)
      @routine = routine
    end

    def preview(changes)
      base = @routine.intervals.ordered.map { |i| interval_hash(i) }
      fixed = base.select { |i| i[:placement_rule] == "fixed" && SchedulingRoutineInterval::PROTECTED.include?(i[:classification]) }

      input = DayComposer::Input.new(
        approach: changes[:approach] || @routine.approach,
        opens_at: changes[:opens_at] || @routine.opens_at_local,
        closes_at: changes[:closes_at] || @routine.closes_at_local,
        teaching_starts_at: changes[:teaching_starts_at] || @routine.teaching_starts_at_local || "08:00",
        teaching_ends_at: changes[:teaching_ends_at] || @routine.teaching_ends_at_local,
        ordinary_lesson_minutes: changes[:ordinary_lesson_minutes] || @routine.ordinary_lesson_minutes || 40,
        transition_minutes: changes[:transition_minutes] || @routine.transition_minutes,
        desired_period_count: changes[:desired_period_count],
        fixed_activities: changes[:fixed_activities] || fixed.map { |f|
          { starts_at: f[:starts_at_local], ends_at: f[:ends_at_local], classification: f[:classification], label: f[:label] }
        },
        relative_activities: changes[:relative_activities] || relative_from(base),
        flexible_windows: changes[:flexible_windows] || []
      )
      composed = DayComposer.new(input).call

      invalidated = base.select { |i| i.dig(:merged_block, "combined") }.select do |merged|
        units = Array(merged.dig(:merged_block, "ordinary_units"))
        recomputed = composed.teaching_blocks.select { |t| units.include?(t[:period_unit]) }
        recomputed.size != units.size ||
          recomputed.map { |t| t[:duration_minutes] }.sum != merged.dig(:merged_block, "instructional_minutes").to_i
      end

      Preview.new(
        proposed_intervals: composed.intervals,
        findings: composed.findings,
        invalidated_double_periods: invalidated,
        preserved_fixed: fixed
      )
    end

    def apply!(changes, expected_lock_version: nil)
      raise StaleRevision, "confirmed routines require supersede" if @routine.locked_history?

      SchedulingRoutine.transaction do
        locked = SchedulingRoutine.lock.find(@routine.id)
        if expected_lock_version && locked.lock_version != expected_lock_version
          raise StaleRevision, "stale routine revision"
        end

        preview_result = preview(changes)
        raise ArgumentError, "preview has errors" if preview_result.findings.any?(&:error?)

        locked.update!(
          approach: changes[:approach] || locked.approach,
          opens_at_local: changes[:opens_at] || locked.opens_at_local,
          closes_at_local: changes[:closes_at] || locked.closes_at_local,
          teaching_starts_at_local: changes[:teaching_starts_at] || locked.teaching_starts_at_local,
          teaching_ends_at_local: changes[:teaching_ends_at] || locked.teaching_ends_at_local,
          ordinary_lesson_minutes: changes[:ordinary_lesson_minutes] || locked.ordinary_lesson_minutes,
          transition_minutes: changes[:transition_minutes] || locked.transition_minutes,
          status: locked.status == "ready" ? "draft" : locked.status
        )
        locked.intervals.delete_all
        preview_result.proposed_intervals.each do |row|
          locked.intervals.create!(
            classification: row[:classification],
            label: row[:label],
            starts_at_local: row[:starts_at_local],
            ends_at_local: row[:ends_at_local],
            duration_minutes: row[:duration_minutes],
            placement_rule: row[:placement_rule] || "fixed",
            placement_payload: row[:placement_payload] || {},
            period_unit: row[:period_unit],
            merged_block: row[:merged_block] || {},
            position: row[:position] || 0,
            provenance: row[:provenance] || "derived"
          )
        end
        locked
      end
    end

    private

    def interval_hash(interval)
      {
        classification: interval.classification,
        label: interval.label,
        starts_at_local: interval.starts_at_local,
        ends_at_local: interval.ends_at_local,
        duration_minutes: interval.duration_minutes,
        placement_rule: interval.placement_rule,
        placement_payload: interval.placement_payload,
        period_unit: interval.period_unit,
        merged_block: interval.merged_block,
        provenance: interval.provenance,
        position: interval.position
      }
    end

    def relative_from(base)
      base.select { |i| i[:placement_rule] == "relative_after_period" }.map do |i|
        {
          after_period: i.dig(:placement_payload, "after_period") || i.dig(:placement_payload, :after_period),
          duration_minutes: i[:duration_minutes],
          classification: i[:classification],
          label: i[:label]
        }
      end
    end
  end
end
