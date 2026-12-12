# frozen_string_literal: true

module Family
  class ChildrenController < BaseController
    def index
      set_page!(title: "Children")
      @students = family_access.students
    end

    def show
      @student = family_access.students.find_by(id: params[:id])
      unless @student
        redirect_to family_children_path, alert: "That child is not linked to your verified family access." and return
      end

      set_page!(title: @student.display_name.presence || "#{@student.given_name} #{@student.family_name}")
      @enrolment = Enrolment.active.where(student_id: @student.id).includes(:school).order(created_at: :desc).first
      @class_section = @enrolment&.current_placement&.class_section
    end

  end
end
