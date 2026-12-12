# frozen_string_literal: true

module Scheduling
  # Deterministic routine applicability. Ambiguity is an error — never silent pick.
  class ApplicabilityResolver
    Context = Data.define(
      :school_id, :weekday, :date, :campus_id, :education_level_id, :class_section_id, :shift_key
    )

    Result = Data.define(:routine, :assignment, :findings) do
      def resolved?
        routine.present? && findings.none?(&:error?)
      end
    end

    def initialize(school:, context:)
      @school = school
      @context = context.is_a?(Context) ? context : Context.new(**context)
      @findings = []
    end

    def call
      candidates = SchedulingRoutineAssignment
        .active
        .for_school(@school)
        .includes(:routine)
        .select { |a| matches?(a) }

      active = candidates.select { |a| a.routine&.status == "active" }

      if active.empty?
        @findings << Finding.new(
          code: "no_applicable_routine",
          severity: "error",
          message: "No active routine applies to this context.",
          details: context_details
        )
        return Result.new(routine: nil, assignment: nil, findings: @findings)
      end

      # Specificity score: class > level > campus > school-wide; then priority (lower wins); then id
      ranked = active.sort_by { |a| [ -specificity(a), a.priority, a.id.to_s ] }
      best_score = specificity(ranked.first)
      tied = ranked.select { |a| specificity(a) == best_score && a.priority == ranked.first.priority }

      if tied.size > 1 && tied.map(&:routine_id).uniq.size > 1
        @findings << Finding.new(
          code: "ambiguous_routine_applicability",
          severity: "error",
          message: "Multiple active routines apply with equal specificity. Resolve assignments explicitly.",
          details: context_details.merge(assignment_ids: tied.map(&:id), routine_ids: tied.map(&:routine_id))
        )
        return Result.new(routine: nil, assignment: nil, findings: @findings)
      end

      winner = tied.first
      Result.new(routine: winner.routine, assignment: winner, findings: @findings)
    end

    private

    def matches?(assignment)
      return false unless assignment.covers_weekday?(@context.weekday)
      return false if @context.date && !assignment.covers_date?(@context.date)
      return false if assignment.campus_id.present? && assignment.campus_id != @context.campus_id
      return false if assignment.education_level_id.present? && assignment.education_level_id != @context.education_level_id
      return false if assignment.class_section_id.present? && assignment.class_section_id != @context.class_section_id
      return false if assignment.shift_key.present? && assignment.shift_key != @context.shift_key

      true
    end

    def specificity(assignment)
      score = 0
      score += 8 if assignment.class_section_id.present?
      score += 4 if assignment.education_level_id.present?
      score += 2 if assignment.campus_id.present?
      score += 1 if assignment.shift_key.present?
      score
    end

    def context_details
      {
        school_id: @context.school_id,
        weekday: @context.weekday,
        date: @context.date,
        campus_id: @context.campus_id,
        education_level_id: @context.education_level_id,
        class_section_id: @context.class_section_id,
        shift_key: @context.shift_key
      }
    end
  end
end
