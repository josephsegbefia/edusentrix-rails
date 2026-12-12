# frozen_string_literal: true

module Workspace
  module Timetable
    class ConstraintRulesController < BaseController
      before_action :set_calendar!

      def index
        unless workspace_gate.allow?("timetable.rules.manage") || workspace_gate.allow?("timetable.configure") || workspace_gate.allow?("timetable.read")
          return unless authorize_workspace!("timetable.rules.manage")
        end

        set_page!(title: "Scheduling constraints", breadcrumbs: crumbs("Constraints"))
        @hard = ::Timetable::Constraints::Registry.hard
        @soft = ::Timetable::Constraints::Registry.soft
        @rules = ::Timetable::ConstraintRule.where(school_id: current_school.id, calendar_id: [ nil, @calendar.id ]).index_by(&:code)
        @can_manage = workspace_gate.allow?("timetable.rules.manage")
      end

      def create
        return unless authorize_workspace!("timetable.rules.manage")

        rule_def = ::Timetable::Constraints::Registry.fetch(params[:code])
        raise ArgumentError, "hard constraints are always on" if rule_def.severity == "hard"

        record = ::Timetable::ConstraintRule.find_or_initialize_by(
          organisation_id: current_organisation.id,
          school_id: current_school.id,
          calendar_id: @calendar.id,
          code: rule_def.code
        )
        record.severity = "soft"
        record.status = "active"
        record.parameters = { "weight" => params[:weight].presence&.to_i || 50 }
        record.save!
        redirect_to workspace_timetable_calendar_constraint_rules_path(@calendar), notice: "Soft preference enabled."
      rescue KeyError, ArgumentError, ActiveRecord::RecordInvalid => e
        redirect_to workspace_timetable_calendar_constraint_rules_path(@calendar), alert: e.message
      end

      def update
        return unless authorize_workspace!("timetable.rules.manage")

        record = ::Timetable::ConstraintRule.find_by!(id: params[:id], school_id: current_school.id)
        raise ArgumentError, "hard constraints cannot be disabled" if record.severity == "hard"

        record.status = params[:status].presence || record.status
        if params[:weight].present?
          record.parameters = record.parameters.merge("weight" => params[:weight].to_i)
        end
        record.save!
        redirect_to workspace_timetable_calendar_constraint_rules_path(@calendar), notice: "Constraint preference updated."
      rescue ArgumentError, ActiveRecord::RecordInvalid => e
        redirect_to workspace_timetable_calendar_constraint_rules_path(@calendar), alert: e.message
      end

      def destroy
        return unless authorize_workspace!("timetable.rules.manage")

        record = ::Timetable::ConstraintRule.find_by!(id: params[:id], school_id: current_school.id)
        raise ArgumentError, "hard constraints cannot be removed" if record.severity == "hard"

        record.update!(status: "inactive")
        redirect_to workspace_timetable_calendar_constraint_rules_path(@calendar), notice: "Soft preference disabled."
      rescue ArgumentError => e
        redirect_to workspace_timetable_calendar_constraint_rules_path(@calendar), alert: e.message
      end

      private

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
