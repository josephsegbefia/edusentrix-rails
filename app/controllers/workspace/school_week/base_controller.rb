# frozen_string_literal: true

module Workspace
  module SchoolWeek
    class BaseController < Workspace::BaseController
      before_action :require_current_school!
      before_action :require_school_week_access!

      private

      def require_current_school!
        return if current_school.present?

        redirect_to workspace_path, alert: "Choose a school context to manage the school week."
      end

      def require_school_week_access!
        return if workspace_gate.allow?("scheduling.week.read") || workspace_gate.allow?("scheduling.week.manage")

        redirect_to workspace_path, alert: "You do not have permission to view the school week."
      end

      def require_manage!
        authorize_workspace!("scheduling.week.manage")
      end

      def require_confirm!
        return if workspace_gate.allow?("scheduling.week.confirm") || workspace_gate.allow?("scheduling.week.manage")

        redirect_to workspace_school_week_root_path, alert: "You do not have permission to confirm school week routines."
        false
      end

      def scheduling_auth
        @scheduling_auth ||= Scheduling::Authorization.new(
          actor: current_user,
          membership: current_membership,
          organisation: current_organisation,
          school: current_school
        )
      end

      def adaptive_flow
        @adaptive_flow ||= Scheduling::AdaptiveFlow.new(school: current_school, actor: current_user)
      end

      def campus_relation
        current_school.campuses
      end
    end
  end
end
