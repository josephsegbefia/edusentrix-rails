# frozen_string_literal: true

module Workspace
  module Teaching
    class StudentsController < Workspace::BaseController
      before_action :require_school!

      def index
        return unless authorize_workspace!("teaching.roster.read")

        set_page!(title: "My students", breadcrumbs: [
          { label: "Home", path: workspace_path },
          { label: "My students" }
        ])
        @scope = ::Teaching::AssignmentScope.new(user: current_user, school: current_school)
        @students = @scope.students.includes(:enrolments)
        @classes = @scope.class_sections
        @academic_year = @scope.academic_year
      end

      private

      def require_school!
        return if current_school.present?

        redirect_to workspace_path, alert: "Choose a school context to view assigned students." and return
      end
    end
  end
end
