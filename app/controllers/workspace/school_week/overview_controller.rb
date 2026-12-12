# frozen_string_literal: true

module Workspace
  module SchoolWeek
    class OverviewController < BaseController
      def show
        @routines = SchedulingRoutine.for_school(current_school)
          .includes(:assignments, :intervals, assignments: :education_level)
          .where.not(status: %w[archived superseded])
          .order(Arel.sql("CASE status WHEN 'active' THEN 0 WHEN 'draft' THEN 1 WHEN 'ready' THEN 2 ELSE 3 END"), :name)
        @selected = select_routine(@routines)
        @open_session = SchedulingSetupSession.open_for(current_school, current_user).order(updated_at: :desc).first
        @can_manage = workspace_gate.allow?("scheduling.week.manage")
        @levels = current_school.education_levels.where(status: "active").order(:position, :name).to_a
        if @selected
          @document = editor_document_for(@selected)
          @preview = Scheduling::EditorPreview.new(school: current_school, document: @document).call
          @day_groups = day_groups_for(@selected)
          @active_day_group = params[:day_group].presence || @day_groups.first&.dig(:key)
        end
      end

      private

      def select_routine(routines)
        if params[:routine_id].present?
          routines.find { |r| r.id == params[:routine_id] } || routines.first
        else
          routines.find { |r| r.status == "active" } || routines.first
        end
      end

      def editor_document_for(routine)
        stored = routine.metadata.is_a?(Hash) ? routine.metadata["editor_document"] : nil
        stored.present? ? Scheduling::EditorDocument.from_hash(stored) : Scheduling::EditorDocument.from_routine(routine)
      end

      def day_groups_for(routine)
        days = routine.assignments.select { |a| a.status == "active" }.flat_map { |a| Array(a.weekdays).map(&:to_i) }.uniq.sort
        days = [ 1, 2, 3, 4, 5 ] if days.empty?
        groups = []
        weekday = days.select { |d| (1..5).cover?(d) }
        weekend = days.select { |d| d.zero? || d == 6 }
        if weekday.any?
          if weekday == [ 1, 2, 3, 4 ]
            groups << { key: "regular", label: "Regular day", days: weekday, hint: "Mon–Thu" }
            groups << { key: "friday", label: "Short day", days: [ 5 ], hint: "Friday" } if days.include?(5)
          elsif weekday == [ 1, 2, 3, 4, 5 ]
            groups << { key: "regular", label: "Regular day", days: weekday, hint: "Mon–Fri" }
          else
            groups << { key: "regular", label: "School days", days: weekday, hint: weekday.map { |d| Date::DAYNAMES[d][0, 3] }.join(", ") }
          end
        end
        if weekend.any?
          groups << { key: "weekend", label: "Weekend", days: weekend, hint: "Not operating", off: !days.intersect?(weekend) }
        else
          groups << { key: "weekend", label: "Weekend", days: [ 6, 0 ], hint: "Not operating", off: true }
        end
        groups
      end
    end
  end
end
