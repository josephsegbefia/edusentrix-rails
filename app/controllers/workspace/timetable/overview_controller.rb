# frozen_string_literal: true

module Workspace
  module Timetable
    class OverviewController < BaseController
      def show
        return unless require_read!

        set_page!(title: "Timetable", breadcrumbs: [
          { label: "Home", path: workspace_path },
          { label: "Timetable" }
        ])
        @calendars = ::Timetable::Calendar.where(school_id: current_school.id).includes(:academic_year, :time_slots).order(updated_at: :desc)
        @rooms_count = ::Timetable::Room.where(school_id: current_school.id).count
        @foundation_readiness = ::Timetable::Readiness.new(school: current_school)
        @can_configure = workspace_gate.allow?("timetable.configure")
        @commercially_available = ::Timetable::Access.commercially_available?
        @test_bypass = ::Timetable::Access.test_bypass? && !Entitlements::Gate.enabled?("timetable", organisation: current_organisation, school: current_school)
      end
    end
  end
end
