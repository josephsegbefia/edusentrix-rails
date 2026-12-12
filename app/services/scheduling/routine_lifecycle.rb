# frozen_string_literal: true

module Scheduling
  # Confirm / supersede / archive routines with revision preservation.
  class RoutineLifecycle
    class StaleRevision < StandardError; end
    class InvalidState < StandardError; end

    def initialize(routine:, actor:)
      @routine = routine
      @actor = actor
    end

    def confirm!(expected_lock_version: nil)
      raise InvalidState, "routine not confirmable" unless @routine.confirmable?
      raise InvalidState, "routine has no intervals" if @routine.intervals.empty?

      SchedulingRoutine.transaction do
        locked = SchedulingRoutine.lock.find(@routine.id)
        if expected_lock_version && locked.lock_version != expected_lock_version
          raise StaleRevision, "stale routine revision"
        end

        # Do not silently replace another active routine for overlapping assignments —
        # caller must supersede explicitly or archive conflicts first.
        overlapping_active = overlapping_active_assignments(locked)
        if overlapping_active.any?
          raise InvalidState,
                "active routine(s) already cover overlapping assignments: #{overlapping_active.map(&:routine_id).uniq.join(', ')}"
        end

        locked.update!(
          status: "active",
          confirmed_by: @actor,
          confirmed_at: Time.current
        )
        locked
      end
    end

    def supersede_with!(replacement:, expected_lock_version: nil)
      SchedulingRoutine.transaction do
        locked = SchedulingRoutine.lock.find(@routine.id)
        if expected_lock_version && locked.lock_version != expected_lock_version
          raise StaleRevision, "stale routine revision"
        end
        raise InvalidState, "only active routines can be superseded" unless locked.status == "active"

        repl = SchedulingRoutine.lock.find(replacement.id)
        raise InvalidState, "replacement must be confirmable" unless repl.confirmable?

        locked.update!(status: "superseded", superseded_by: repl)
        repl.update!(
          status: "active",
          confirmed_by: @actor,
          confirmed_at: Time.current
        )
        # Move assignments to replacement without rewriting history on locked intervals
        locked.assignments.active.find_each do |a|
          a.update!(routine: repl)
        end
        repl
      end
    end

    def archive!
      SchedulingRoutine.transaction do
        locked = SchedulingRoutine.lock.find(@routine.id)
        raise InvalidState, "cannot archive with active assignments" if locked.assignments.active.exists?

        locked.update!(status: "archived")
        locked
      end
    end

    # Permanently remove an unfinished draft/ready routine and its exclusive dependents.
    # Active, superseded, and archived history are never destroyed here.
    def destroy_if_safe!
      SchedulingRoutine.transaction do
        locked = SchedulingRoutine.lock.find(@routine.id)
        unless locked.status.in?(%w[draft ready])
          raise InvalidState, "only unfinished draft schedules can be discarded"
        end
        if locked.confirmed_at.present?
          raise InvalidState, "confirmed schedules cannot be discarded; archive instead"
        end
        if referenced_by_timetable?(locked)
          raise InvalidState, "routine referenced by timetable catalogue; archive instead"
        end

        # Assignments use dependent: :restrict_with_exception — remove exclusively owned
        # draft dependents by id, then destroy the routine (intervals cascade).
        SchedulingRoutineAssignment.where(routine_id: locked.id).delete_all
        SchedulingRoutineInterval.where(routine_id: locked.id).delete_all
        locked.reload.destroy!
      end
    end

    alias discard_draft! destroy_if_safe!

    private

    def overlapping_active_assignments(routine)
      pending = routine.assignments.active.to_a
      return [] if pending.empty?

      SchedulingRoutineAssignment.active
        .for_school(routine.school)
        .where.not(routine_id: routine.id)
        .includes(:routine)
        .select { |a| a.routine&.status == "active" }
        .select { |existing| pending.any? { |p| assignments_overlap?(existing, p) } }
    end

    def assignments_overlap?(a, b)
      return false if a.campus_id.present? && b.campus_id.present? && a.campus_id != b.campus_id
      return false if a.education_level_id.present? && b.education_level_id.present? && a.education_level_id != b.education_level_id
      return false if a.class_section_id.present? && b.class_section_id.present? && a.class_section_id != b.class_section_id
      return false if a.shift_key.present? && b.shift_key.present? && a.shift_key != b.shift_key

      (Array(a.weekdays).map(&:to_i) & Array(b.weekdays).map(&:to_i)).any?
    end

    def referenced_by_timetable?(routine)
      return false unless ActiveRecord::Base.connection.table_exists?(:timetable_time_slots)
      return false unless Timetable::TimeSlot.column_names.include?("scheduling_routine_id")

      Timetable::TimeSlot.where(scheduling_routine_id: routine.id).exists?
    end
  end
end
