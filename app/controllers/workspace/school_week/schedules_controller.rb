# frozen_string_literal: true

module Workspace
  module SchoolWeek
    class SchedulesController < BaseController
      before_action :require_manage!

      def new
        @document = Scheduling::EditorDocument.blank(
          "campus_id" => current_school.campuses.order(:display_name).first&.id,
          "teaching_starts_at" => "08:00",
          "teaching_ends_at" => "14:30",
          "ordinary_lesson_minutes" => 40
        )
        @campuses = current_school.campuses.order(:display_name).to_a
        @levels = current_school.education_levels.where(status: "active").order(:position, :name).to_a
        @preview = Scheduling::EditorPreview.new(school: current_school, document: @document).call
      end

      def create
        document = document_params
        routine = Scheduling::RoutineFactory.new(school: current_school, actor: current_user).create_draft!(document)
        redirect_to edit_workspace_school_week_routine_path(routine), notice: "Draft schedule created. Customize it, then save."
      rescue ArgumentError => e
        @document = Scheduling::EditorDocument.from_hash(document_params)
        @campuses = current_school.campuses.order(:display_name).to_a
        @levels = current_school.education_levels.where(status: "active").order(:position, :name).to_a
        @preview = Scheduling::EditorPreview.new(school: current_school, document: @document).call
        flash.now[:alert] = e.message
        render :new, status: :unprocessable_entity
      end

      def preview
        @document = Scheduling::EditorDocument.from_hash(document_params)
        @preview = Scheduling::EditorPreview.new(school: current_school, document: @document).call
        respond_to do |format|
          format.turbo_stream
          format.html { render partial: "workspace/school_week/schedules/preview", locals: { preview: @preview } }
        end
      end

      def resume_draft
        session = SchedulingSetupSession.open_for(current_school, current_user).order(updated_at: :desc).first
        redirect_to workspace_school_week_root_path, alert: "No unfinished draft found." and return unless session

        conversion = Scheduling::DraftConverter.new(school: current_school, session: session).call
        routine = Scheduling::RoutineFactory.new(school: current_school, actor: current_user).create_draft!(conversion.document)
        meta = session.metadata.merge(
          "editor_mode" => "visual_r1",
          "converted_to_routine_id" => routine.id,
          "conversion_warnings" => conversion.warnings,
          "conversion_dropped" => conversion.dropped_keys
        )
        session.update!(status: "completed", metadata: meta, active_routine_id: routine.id)
        notice = "Draft opened in the visual editor."
        notice = "#{notice} #{conversion.warnings.first}" if conversion.warnings.any?
        redirect_to edit_workspace_school_week_routine_path(routine), notice: notice
      rescue ArgumentError => e
        # Invalid hours etc. — still open editor with document for correction via temporary draft using soft create
        session = SchedulingSetupSession.open_for(current_school, current_user).order(updated_at: :desc).first
        conversion = Scheduling::DraftConverter.new(school: current_school, session: session).call
        doc = conversion.document
        # Force valid placeholder close if invalid so draft can open for correction
        if conversion.invalid_fields.include?("opens_closes")
          doc["closes_at"] = nil
          doc["opens_at"] = conversion.document["opens_at"]
        end
        # Create with minimal valid teaching window if needed
        doc["teaching_starts_at"] ||= "08:00"
        doc["teaching_ends_at"] ||= "14:30"
        doc["closes_at"] = doc["teaching_ends_at"] if doc["closes_at"].blank?
        doc["opens_at"] = doc["teaching_starts_at"] if doc["opens_at"].blank?
        routine = Scheduling::RoutineFactory.new(school: current_school, actor: current_user).create_draft!(doc)
        session.update!(
          status: "completed",
          metadata: session.metadata.merge(
            "editor_mode" => "visual_r1",
            "converted_to_routine_id" => routine.id,
            "conversion_warnings" => conversion.warnings + [ e.message ],
            "original_invalid_opens_closes" => session.answer("q.opens_closes")
          ),
          active_routine_id: routine.id
        )
        redirect_to edit_workspace_school_week_routine_path(routine),
                    alert: "Opened for correction. #{conversion.warnings.first || e.message}"
      end

      def discard_draft
        session = SchedulingSetupSession.open_for(current_school, current_user).order(updated_at: :desc).first
        redirect_to workspace_school_week_root_path, alert: "No unfinished draft found." and return unless session

        Scheduling::DraftCleanup.new(school: current_school, actor: current_user).discard_session!(session)
        redirect_to workspace_school_week_root_path, notice: "Unfinished draft discarded."
      rescue ArgumentError => e
        redirect_to workspace_school_week_root_path, alert: e.message
      end

      private

      def document_params
        raw = params.fetch(:schedule, {}).permit(
          :name, :approach, :all_levels, :campus_id,
          :opens_at, :closes_at, :teaching_starts_at, :teaching_ends_at,
          :ordinary_lesson_minutes, :transition_minutes, :desired_period_count,
          education_level_ids: [], weekdays: [], operating_days: [],
          activities: [ :id, :classification, :label, :starts_at, :ends_at, :duration_minutes, :placement_rule, :after_period ],
          flexible_windows: [ :starts_at, :ends_at, :label ]
        ).to_h
        Scheduling::EditorDocument.from_hash(raw).tap do |doc|
          doc["all_levels"] = cast_all_levels(params.dig(:schedule, :all_levels))
          doc["weekdays"] = Array(doc["weekdays"].presence || doc["operating_days"]).map(&:to_i)
          doc["operating_days"] = doc["weekdays"]
          doc["ordinary_lesson_minutes"] = doc["ordinary_lesson_minutes"].to_i
          doc["transition_minutes"] = doc["transition_minutes"].to_i
        end
      end

      def cast_all_levels(value)
        Array(value).flatten.map { |v| ActiveModel::Type::Boolean.new.cast(v) }.any?
      end
    end
  end
end
