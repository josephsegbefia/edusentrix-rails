# frozen_string_literal: true

module Workspace
  module Timetable
    class CalendarsController < BaseController
      before_action :set_calendar!, only: %i[show edit update validate_configuration snapshot]

      def index
        return unless require_read!

        set_page!(title: "Scheduling calendars", breadcrumbs: timetable_crumbs("Calendars"))
        @calendars = ::Timetable::Calendar.where(school_id: current_school.id).includes(:academic_year, :campus).order(:name)
      end

      def show
        return unless require_read!

        set_page!(title: @calendar.name, breadcrumbs: timetable_crumbs(@calendar.name))
        @readiness = ::Timetable::ConfigurationReadiness.new(calendar: @calendar)
        @validation = ::Timetable::ConfigurationValidator.new(calendar: @calendar).call
        @time_slots = @calendar.time_slots.order(:position, :starts_at_local)
        @requirements_count = @calendar.lesson_requirements.count
        @availability_count = @calendar.teacher_availabilities.count
        @can_configure = workspace_gate.allow?("timetable.configure")
      end

      def new
        return unless require_configure!

        set_page!(title: "New scheduling calendar", breadcrumbs: timetable_crumbs("New calendar"))
        @calendar = ::Timetable::Calendar.new(
          organisation: current_organisation,
          school: current_school,
          status: "draft",
          teaching_days: [ 1, 2, 3, 4, 5 ]
        )
        load_form_options
      end

      def create
        return unless require_configure!

        @calendar = ::Timetable::Calendar.new(calendar_params.merge(
          organisation: current_organisation,
          school: current_school,
          status: "draft"
        ))
        if @calendar.save
          redirect_to workspace_timetable_calendar_path(@calendar), notice: "Scheduling calendar created."
        else
          load_form_options
          set_page!(title: "New scheduling calendar", breadcrumbs: timetable_crumbs("New calendar"))
          render :new, status: :unprocessable_entity
        end
      end

      def edit
        return unless require_configure!

        set_page!(title: "Edit #{@calendar.name}", breadcrumbs: timetable_crumbs("Edit"))
        load_form_options
      end

      def update
        return unless require_configure!

        if @calendar.update(calendar_params)
          redirect_to workspace_timetable_calendar_path(@calendar), notice: "Scheduling calendar updated."
        else
          load_form_options
          set_page!(title: "Edit #{@calendar.name}", breadcrumbs: timetable_crumbs("Edit"))
          render :edit, status: :unprocessable_entity
        end
      end

      def validate_configuration
        return unless require_configure!

        @validation = ::Timetable::ConfigurationValidator.new(calendar: @calendar).call
        @readiness = ::Timetable::ConfigurationReadiness.new(calendar: @calendar)
        flash_key = @validation.ok ? :notice : :alert
        redirect_to workspace_timetable_calendar_path(@calendar), flash_key => (
          @validation.ok ? "Configuration validation passed with readiness: #{@readiness.status}." : "Configuration has issues — review the readiness checklist."
        )
      end

      def snapshot
        return unless require_configure!

        version = ::Timetable::GenerationInputBuilder.new(calendar: @calendar).persist_snapshot!(actor: current_user)
        redirect_to workspace_timetable_calendar_path(@calendar), notice: "Immutable configuration snapshot v#{version.version_number} saved for future generation."
      rescue ArgumentError => e
        redirect_to workspace_timetable_calendar_path(@calendar), alert: e.message
      end

      private

      def calendar_params
        permitted = params.require(:timetable_calendar).permit(
          :name, :academic_year_id, :academic_period_id, :campus_id, :status,
          teaching_days: []
        )
        permitted[:teaching_days] = Array(permitted[:teaching_days]).reject(&:blank?).map(&:to_i)
        permitted
      end

      def load_form_options
        @academic_years = AcademicYear.where(school_id: current_school.id).order(starts_on: :desc)
        @campuses = current_school.campuses.where(status: %w[active suspended]).order(:display_name)
      end

      def timetable_crumbs(label)
        [
          { label: "Home", path: workspace_path },
          { label: "Timetable", path: workspace_timetable_root_path },
          { label: label }
        ]
      end
    end
  end
end
