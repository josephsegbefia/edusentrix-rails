# frozen_string_literal: true

module Scheduling
  # Dependency-aware removal of unfinished School week drafts (ED2-07S-R2-PRE).
  # Never touches active / superseded / archived operational routines.
  class DraftCleanup
    Result = Data.define(
      :removed_routines, :removed_intervals, :removed_assignments,
      :removed_sessions, :skipped, :protected_counts
    )

    def initialize(school: nil, actor: nil)
      @school = school
      @actor = actor
    end

    def call
      removed_routines = []
      removed_intervals = 0
      removed_assignments = 0
      removed_sessions = []
      skipped = []

      ActiveRecord::Base.transaction do
        draft_scope.find_each do |routine|
          if referenced_by_timetable?(routine) || routine.confirmed_at.present?
            skipped << { type: "SchedulingRoutine", id: routine.id, reason: "protected dependency" }
            next
          end

          interval_count = routine.intervals.count
          assignment_count = routine.assignments.count
          Scheduling::RoutineLifecycle.new(routine: routine, actor: @actor || routine.confirmed_by).destroy_if_safe!
          removed_routines << { id: routine.id, school_id: routine.school_id, name: routine.name, status: routine.status }
          removed_intervals += interval_count
          removed_assignments += assignment_count
        end

        session_scope.find_each do |session|
          removed_sessions << { id: session.id, school_id: session.school_id, status: session.status, current_question: session.current_question }
          session.destroy!
        end
      end

      Result.new(
        removed_routines: removed_routines,
        removed_intervals: removed_intervals,
        removed_assignments: removed_assignments,
        removed_sessions: removed_sessions,
        skipped: skipped,
        protected_counts: {
          "SchedulingRoutine.active" => SchedulingRoutine.where(status: "active").count,
          "SchedulingRoutine.superseded" => SchedulingRoutine.where(status: "superseded").count,
          "SchedulingRoutine.archived" => SchedulingRoutine.where(status: "archived").count
        }
      )
    end

    def discard_session!(session)
      raise ArgumentError, "session required" unless session
      raise ArgumentError, "only unfinished setup sessions can be discarded" unless session.status.in?(%w[in_progress abandoned])
      raise ArgumentError, "session is outside school scope" if @school && session.school_id != @school.id

      session.destroy!
      session
    end

    private

    def draft_scope
      scope = SchedulingRoutine.where(status: %w[draft ready])
      scope = scope.where(school_id: @school.id) if @school
      scope
    end

    def session_scope
      scope = SchedulingSetupSession.where(status: %w[in_progress abandoned])
      scope = scope.where(school_id: @school.id) if @school
      scope
    end

    def referenced_by_timetable?(routine)
      return false unless ActiveRecord::Base.connection.table_exists?(:timetable_time_slots)
      return false unless Timetable::TimeSlot.column_names.include?("scheduling_routine_id")

      Timetable::TimeSlot.where(scheduling_routine_id: routine.id).exists?
    end
  end
end
