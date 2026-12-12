# frozen_string_literal: true

module Workspace
  module Timetable
    class TimeSlotsController < BaseController
      before_action :set_calendar!
      before_action :set_slot!, only: %i[edit update destroy]

      def index
        return unless require_read!

        set_page!(title: "Teaching periods", breadcrumbs: crumbs("Periods"))
        @time_slots = @calendar.time_slots.order(:position, :starts_at_local)
        @can_configure = workspace_gate.allow?("timetable.configure")
      end

      def new
        return unless require_configure!

        set_page!(title: "Add period", breadcrumbs: crumbs("Add period"))
        @time_slot = @calendar.time_slots.new(slot_kind: "teaching", position: @calendar.time_slots.count + 1, duration_minutes: 40)
      end

      def create
        return unless require_configure!

        @time_slot = @calendar.time_slots.new(slot_params)
        apply_duration!(@time_slot)
        if @time_slot.save
          redirect_to workspace_timetable_calendar_time_slots_path(@calendar), notice: "Period saved."
        else
          set_page!(title: "Add period", breadcrumbs: crumbs("Add period"))
          render :new, status: :unprocessable_entity
        end
      end

      def edit
        return unless require_configure!

        set_page!(title: "Edit period", breadcrumbs: crumbs("Edit period"))
      end

      def update
        return unless require_configure!

        @time_slot.assign_attributes(slot_params)
        apply_duration!(@time_slot)
        if @time_slot.save
          redirect_to workspace_timetable_calendar_time_slots_path(@calendar), notice: "Period updated."
        else
          set_page!(title: "Edit period", breadcrumbs: crumbs("Edit period"))
          render :edit, status: :unprocessable_entity
        end
      end

      def destroy
        return unless require_configure!

        @time_slot.destroy!
        redirect_to workspace_timetable_calendar_time_slots_path(@calendar), notice: "Period removed."
      end

      private

      def set_slot!
        @time_slot = @calendar.time_slots.find_by(id: params[:id])
        redirect_to workspace_timetable_calendar_time_slots_path(@calendar), alert: "Period not found." unless @time_slot
      end

      def slot_params
        params.require(:timetable_time_slot).permit(:code, :label, :slot_kind, :position, :starts_at_local, :ends_at_local, :duration_minutes)
      end

      def apply_duration!(slot)
        return if slot.duration_minutes.present? && slot.duration_minutes.positive?
        return if slot.starts_at_local.blank? || slot.ends_at_local.blank?

        start_m, end_m = [ slot.starts_at_local, slot.ends_at_local ].map do |hhmm|
          h, m = hhmm.to_s.split(":").map(&:to_i)
          h * 60 + m
        end
        slot.duration_minutes = [ end_m - start_m, 1 ].max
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
