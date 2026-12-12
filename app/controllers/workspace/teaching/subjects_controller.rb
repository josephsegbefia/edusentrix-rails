# frozen_string_literal: true

module Workspace
  module Teaching
    class SubjectsController < Workspace::BaseController
      before_action :require_school!

      def index
        return unless authorize_workspace!("teaching.assignments.read")

        set_page!(title: "My subjects", breadcrumbs: [
          { label: "Home", path: workspace_path },
          { label: "My subjects" }
        ])
        @scope = ::Teaching::AssignmentScope.new(user: current_user, school: current_school)
        @assignments = @scope.assignments.select { |a| a.subject_id.present? }
        @academic_year = @scope.academic_year
      end

      private

      def require_school!
        return if current_school.present?

        redirect_to workspace_path, alert: "Choose a school context to view teaching subjects." and return
      end
    end
  end
end
