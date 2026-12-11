# frozen_string_literal: true

module Timetable
  module Constraints
    # Extensible constraint catalogue. Hard constraints must never be silently
    # downgraded to soft preferences to force a "successful" generation.
    module Registry
      Rule = Data.define(:code, :severity, :name, :description, :default_enabled)

      HARD = [
        Rule.new("teacher_double_booking", "hard", "Teacher double-booking", "A teacher cannot teach two allocations in the same day/time slot", true),
        Rule.new("class_double_booking", "hard", "Class double-booking", "A class cannot have two lessons in the same day/time slot", true),
        Rule.new("room_double_booking", "hard", "Room double-booking", "A room cannot host two allocations in the same day/time slot", true),
        Rule.new("teacher_unavailability", "hard", "Teacher unavailability", "Allocations cannot place teachers outside declared availability", true),
        Rule.new("invalid_subject_assignment", "hard", "Invalid subject assignment", "Subject must be an effective offering for the class and eligible for the teacher", true),
        Rule.new("invalid_academic_context", "hard", "Invalid academic context", "Allocations must match calendar academic year/period and school ancestry", true),
        Rule.new("invalid_institutional_context", "hard", "Invalid institutional context", "Campus/school/organisation scope must be consistent", true),
        Rule.new("outside_allowed_intervals", "hard", "Outside allowed intervals", "Teaching allocations only in teaching time slots", true),
        Rule.new("protected_non_teaching", "hard", "Protected breaks/assemblies", "Breaks and assemblies cannot receive teaching allocations", true)
      ].freeze

      SOFT = [
        Rule.new("balanced_subject_distribution", "soft", "Balanced subject distribution", "Spread subject lessons across the week", true),
        Rule.new("reduced_teacher_idle_gaps", "soft", "Reduced teacher idle gaps", "Prefer compact teacher daily schedules", true),
        Rule.new("balanced_daily_workload", "soft", "Balanced daily workloads", "Avoid overloaded single days for teachers/classes", true),
        Rule.new("preferred_teaching_times", "soft", "Preferred teaching times", "Honour preferred periods when configured", false),
        Rule.new("consecutive_lesson_preference", "soft", "Consecutive lesson preference", "Prefer double periods when required", false),
        Rule.new("avoid_room_changes", "soft", "Avoid unnecessary room changes", "Prefer stable rooms for a class day", true),
        Rule.new("space_repeated_subjects", "soft", "Space repeated subjects", "Avoid clustering the same subject excessively", true),
        Rule.new("fair_less_desirable_periods", "soft", "Fair less-desirable periods", "Distribute early/late periods fairly", true)
      ].freeze

      module_function

      def all
        HARD + SOFT
      end

      def hard
        HARD
      end

      def soft
        SOFT
      end

      def fetch(code)
        all.find { |rule| rule.code == code.to_s } || raise(KeyError, "unknown constraint #{code}")
      end

      def hard?(code)
        fetch(code).severity == "hard"
      end
    end
  end
end
