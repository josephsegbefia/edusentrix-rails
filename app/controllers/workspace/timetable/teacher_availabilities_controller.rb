# frozen_string_literal: true

module Workspace
  module Timetable
    class TeacherAvailabilitiesController < BaseController
      before_action :set_calendar!
      before_action :set_row!, only: %i[edit update destroy]

      def index
        unless workspace_gate.allow?("timetable.availability.manage") || workspace_gate.allow?("timetable.configure") || workspace_gate.allow?("timetable.read")
          return unless authorize_workspace!("timetable.availability.manage")
        end

        set_page!(title: "Teacher availability", breadcrumbs: crumbs("Availability"))
        @rows = @calendar.teacher_availabilities.includes(:staff_member).order(:staff_member_id, :day_of_week, :starts_at_local)
        @default_policy = "Absence of availability records is treated as unconstrained until administrators configure hard unavailability."
        @can_manage = workspace_gate.allow?("timetable.availability.manage")
      end


      def new
        return unless authorize_workspace!("timetable.availability.manage")

        set_page!(title: "Add availability", breadcrumbs: crumbs("Add availability"))
        @row = @calendar.teacher_availabilities.new(available: true, day_of_week: 1, starts_at_local: "08:00", ends_at_local: "15:00")
        load_staff
      end

      def create
        return unless authorize_workspace!("timetable.availability.manage")

        @row = @calendar.teacher_availabilities.new(row_params)
        if @row.save
          redirect_to workspace_timetable_calendar_teacher_availabilities_path(@calendar), notice: "Availability saved."
        else
          load_staff
          set_page!(title: "Add availability", breadcrumbs: crumbs("Add availability"))
          render :new, status: :unprocessable_entity
        end
      end

      def edit
        return unless authorize_workspace!("timetable.availability.manage")

        set_page!(title: "Edit availability", breadcrumbs: crumbs("Edit availability"))
        load_staff
      end

      def update
        return unless authorize_workspace!("timetable.availability.manage")

        if @row.update(row_params)
          redirect_to workspace_timetable_calendar_teacher_availabilities_path(@calendar), notice: "Availability updated."
        else
          load_staff
          set_page!(title: "Edit availability", breadcrumbs: crumbs("Edit availability"))
          render :edit, status: :unprocessable_entity
        end
      end

      def destroy
        return unless authorize_workspace!("timetable.availability.manage")

        @row.destroy!
        redirect_to workspace_timetable_calendar_teacher_availabilities_path(@calendar), notice: "Availability removed."
      end

      private

      def set_row!
        @row = @calendar.teacher_availabilities.find_by(id: params[:id])
        redirect_to workspace_timetable_calendar_teacher_availabilities_path(@calendar), alert: "Record not found." unless @row
      end

      def row_params
        params.require(:timetable_teacher_availability).permit(
          :staff_member_id, :day_of_week, :starts_at_local, :ends_at_local, :available
        )
      end

      def load_staff
        @staff = StaffMember.active.where(school_id: current_school.id).order(:display_name)
      end

      def crumbs(label)
        [
          { label: "Home", path: workspace_path },
          { label: "Timetable", path: workspace_timetable_root_path },
          { label: @calendar.name, path: workspace_timetable_calendar_path(@calendar) },
          { label: label }
        ]
      end
    end
  end
end
