# frozen_string_literal: true

module Workspace
  module Timetable
    class RoomsController < BaseController
      before_action :set_room!, only: %i[edit update destroy]

      def index
        unless workspace_gate.allow?("timetable.facilities.manage") || workspace_gate.allow?("timetable.configure") || workspace_gate.allow?("timetable.read")
          return unless authorize_workspace!("timetable.facilities.manage")
        end

        set_page!(title: "Rooms & facilities", breadcrumbs: [
          { label: "Home", path: workspace_path },
          { label: "Timetable", path: workspace_timetable_root_path },
          { label: "Rooms" }
        ])
        @rooms = ::Timetable::Room.where(school_id: current_school.id).order(:code)
        @can_manage = workspace_gate.allow?("timetable.facilities.manage")
      end

      def new
        return unless authorize_workspace!("timetable.facilities.manage")

        set_page!(title: "Add room", breadcrumbs: room_crumbs("Add"))
        @room = ::Timetable::Room.new(organisation: current_organisation, school: current_school, status: "active")
        load_campuses
      end

      def create
        return unless authorize_workspace!("timetable.facilities.manage")

        @room = ::Timetable::Room.new(room_params.merge(organisation: current_organisation, school: current_school, status: "active"))
        @room.facility_type = params.dig(:timetable_room, :facility_type)
        if @room.save
          redirect_to workspace_timetable_rooms_path, notice: "Room saved."
        else
          load_campuses
          set_page!(title: "Add room", breadcrumbs: room_crumbs("Add"))
          render :new, status: :unprocessable_entity
        end
      end

      def edit
        return unless authorize_workspace!("timetable.facilities.manage")

        set_page!(title: "Edit room", breadcrumbs: room_crumbs("Edit"))
        load_campuses
      end

      def update
        return unless authorize_workspace!("timetable.facilities.manage")

        @room.assign_attributes(room_params)
        @room.facility_type = params.dig(:timetable_room, :facility_type)
        if @room.save
          redirect_to workspace_timetable_rooms_path, notice: "Room updated."
        else
          load_campuses
          set_page!(title: "Edit room", breadcrumbs: room_crumbs("Edit"))
          render :edit, status: :unprocessable_entity
        end
      end

      def destroy
        return unless authorize_workspace!("timetable.facilities.manage")

        @room.update!(status: "archived")
        redirect_to workspace_timetable_rooms_path, notice: "Room archived."
      end

      private

      def set_room!
        @room = ::Timetable::Room.find_by(id: params[:id], school_id: current_school.id)
        redirect_to workspace_timetable_rooms_path, alert: "Room not found." unless @room
      end

      def room_params
        params.require(:timetable_room).permit(:code, :name, :campus_id, :capacity, :status)
      end

      def load_campuses
        @campuses = current_school.campuses.where(status: %w[active suspended]).order(:display_name)
      end

      def room_crumbs(label)
        [
          { label: "Home", path: workspace_path },
          { label: "Timetable", path: workspace_timetable_root_path },
          { label: "Rooms", path: workspace_timetable_rooms_path },
          { label: label }
        ]
      end
    end
  end
end
