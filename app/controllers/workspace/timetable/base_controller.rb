# frozen_string_literal: true

module Workspace
  module Timetable
    class BaseController < Workspace::BaseController
      before_action :require_current_school!
      before_action :require_timetable_configuration_access!

      private

      def require_current_school!
        return if current_school.present?

        redirect_to workspace_path, alert: "Choose a school context to manage Timetable." and return
      end

      def require_timetable_configuration_access!
        return if ::Timetable::Access.configuration_accessible?(organisation: current_organisation, school: current_school)

        redirect_to workspace_solutions_path, alert: "Timetable configuration is available when the school has an authorized Timetable entitlement (or an approved test-only bypass)." and return
      end

      def require_configure!
        authorize_workspace!("timetable.configure")
      end

      def require_read!
        return true if workspace_gate.allow?("timetable.configure") || workspace_gate.allow?("timetable.read")

        authorize_workspace!("timetable.read")
      end

      def set_calendar!
        @calendar = ::Timetable::Calendar.find_by(id: params[:calendar_id] || params[:id], school_id: current_school.id)
        return if @calendar

        redirect_to workspace_timetable_calendars_path, alert: "Scheduling calendar not found in this school." and return
      end
    end
  end
end
