# frozen_string_literal: true

module Workspace
  module SchoolWeek
    class RoutinesController < BaseController
      before_action :load_routine
      before_action :require_manage!, except: %i[show]

      def show
        scheduling_auth.ensure_routine_tenant!(@routine)
        @document = editor_document
        @preview = Scheduling::EditorPreview.new(school: current_school, document: @document).call
      end

      def edit
        scheduling_auth.ensure_routine_tenant!(@routine)
        if @routine.status.in?(%w[active superseded archived])
          redirect_to workspace_school_week_routine_path(@routine),
                      alert: "Active schedules are edited by creating a draft copy or replacement." and return
        end
        prepare_editor!
      end

      def update
        scheduling_auth.ensure_routine_tenant!(@routine)
        document = document_params
        updated = Scheduling::RoutineFactory.new(school: current_school, actor: current_user)
          .update_draft!(@routine, document, expected_lock_version: params[:lock_version])
        redirect_to edit_workspace_school_week_routine_path(updated), notice: "Schedule saved as draft."
      rescue Scheduling::RoutineEditor::StaleRevision
        redirect_to edit_workspace_school_week_routine_path(@routine), alert: "This schedule changed elsewhere. Refresh and try again."
      rescue ArgumentError => e
        @document = Scheduling::EditorDocument.from_hash(document_params)
        prepare_editor!(document: @document)
        flash.now[:alert] = e.message
        render :edit, status: :unprocessable_entity
      end

      def preview
        scheduling_auth.ensure_routine_tenant!(@routine)
        @document = Scheduling::EditorDocument.from_hash(document_params)
        @preview = Scheduling::EditorPreview.new(school: current_school, document: @document).call
        @sequence = params[:sequence].to_i
        respond_to do |format|
          format.turbo_stream
          format.html {
            render partial: "workspace/school_week/routines/timeline",
                   locals: {
                     preview: @preview,
                     editable: true,
                     activities: Array(@document["activities"])
                   }
          }
        end
      end

      def confirm
        scheduling_auth.ensure_routine_tenant!(@routine)
        require_confirm!
        document = editor_document
        Scheduling::RoutineFactory.new(school: current_school, actor: current_user)
          .update_draft!(@routine, document, expected_lock_version: params[:lock_version]) if @routine.status.in?(%w[draft ready])
        Scheduling::RoutineLifecycle.new(routine: @routine.reload, actor: current_user).confirm!
        redirect_to workspace_school_week_root_path(routine_id: @routine.id), notice: "Schedule saved and active."
      rescue ArgumentError, Scheduling::RoutineLifecycle::InvalidState, Scheduling::RoutineLifecycle::StaleRevision => e
        redirect_to edit_workspace_school_week_routine_path(@routine), alert: e.message
      end

      def exception
        scheduling_auth.ensure_routine_tenant!(@routine)
        day = params.require(:weekday).to_i
        source_doc = editor_document
        exception_doc = source_doc.merge(
          "name" => "#{source_doc['name']} — #{Date::DAYNAMES[day]}",
          "weekdays" => [ day ],
          "operating_days" => [ day ],
          "exception_of_routine_id" => @routine.id,
          "teaching_ends_at" => params[:teaching_ends_at].presence || source_doc["teaching_ends_at"],
          "closes_at" => params[:closes_at].presence || source_doc["closes_at"]
        )
        # Flag incompatible activities past new close
        close = exception_doc["closes_at"].presence || exception_doc["teaching_ends_at"]
        if close.present? && Scheduling::TimeMath.valid_hhmm?(close.to_s)
          close_m = Scheduling::TimeMath.parse_minutes(close)
          incompatible = Array(exception_doc["activities"]).select { |a|
            ends = a.stringify_keys["ends_at"]
            ends.present? && Scheduling::TimeMath.valid_hhmm?(ends.to_s) && Scheduling::TimeMath.parse_minutes(ends) > close_m
          }
          exception_doc["activities"] = Array(exception_doc["activities"]) # keep; editor shows findings
          flash_notice = incompatible.any? ? "Friday draft created. #{incompatible.size} activities end after the new close time — adjust or remove them." : "Weekday exception draft created."
        else
          flash_notice = "Weekday exception draft created."
        end
        draft = Scheduling::RoutineFactory.new(school: current_school, actor: current_user).create_draft!(exception_doc)
        redirect_to edit_workspace_school_week_routine_path(draft), notice: flash_notice
      rescue ArgumentError => e
        redirect_to edit_workspace_school_week_routine_path(@routine), alert: e.message
      end

      def destroy
        discard_draft_routine!
      end

      def discard
        discard_draft_routine!
      end

      def archive
        scheduling_auth.ensure_routine_tenant!(@routine)
        @routine.assignments.active.update_all(status: "archived")
        Scheduling::RoutineLifecycle.new(routine: @routine, actor: current_user).archive!
        redirect_to workspace_school_week_root_path, notice: "Schedule archived."
      rescue Scheduling::RoutineLifecycle::InvalidState => e
        redirect_to workspace_school_week_routine_path(@routine), alert: e.message
      end

      def copy
        scheduling_auth.ensure_routine_tenant!(@routine)
        document = editor_document.merge("name" => "#{@routine.name} (copy)", "source_routine_id" => @routine.id)
        draft = Scheduling::RoutineFactory.new(school: current_school, actor: current_user).create_draft!(document)
        redirect_to edit_workspace_school_week_routine_path(draft), notice: "Draft copy created."
      rescue ArgumentError => e
        redirect_to workspace_school_week_routine_path(@routine), alert: e.message
      end

      private

      def discard_draft_routine!
        scheduling_auth.ensure_routine_tenant!(@routine)
        Scheduling::RoutineLifecycle.new(routine: @routine, actor: current_user).discard_draft!
        redirect_to workspace_school_week_root_path, notice: "Draft schedule discarded."
      rescue Scheduling::RoutineLifecycle::InvalidState => e
        redirect_to workspace_school_week_routine_path(@routine), alert: e.message
      end

      def load_routine
        @routine = SchedulingRoutine.for_school(current_school).includes(:intervals, :assignments).find(params[:id])
      end

      def editor_document
        stored = @routine.metadata.is_a?(Hash) ? @routine.metadata["editor_document"] : nil
        stored.present? ? Scheduling::EditorDocument.from_hash(stored) : Scheduling::EditorDocument.from_routine(@routine)
      end

      def prepare_editor!(document: nil)
        @document = document || editor_document
        @preview = Scheduling::EditorPreview.new(school: current_school, document: @document).call
        @campuses = current_school.campuses.order(:display_name).to_a
        @levels = current_school.education_levels.where(status: "active").order(:position, :name).to_a
        @tab = params[:tab].presence || "daily"
      end

      def document_params
        raw = params.fetch(:schedule, {}).permit(
          :name, :approach, :all_levels, :campus_id,
          :opens_at, :closes_at, :teaching_starts_at, :teaching_ends_at,
          :ordinary_lesson_minutes, :transition_minutes, :desired_period_count,
          education_level_ids: [], weekdays: [], operating_days: [],
          activities: [ :id, :classification, :label, :starts_at, :ends_at, :duration_minutes, :placement_rule, :after_period ],
          flexible_windows: [ :starts_at, :ends_at, :label ]
        ).to_h
        # Merge activities from nested form or JSON blob
        if params[:activities_json].present?
          begin
            raw["activities"] = JSON.parse(params[:activities_json])
          rescue JSON::ParserError
            raw["activities"] ||= []
          end
        end
        # Structural period combination is a Timetable responsibility — never accept it from Core.
        raw.delete("combined_units")
        Scheduling::EditorDocument.from_hash(raw).tap do |doc|
          doc["all_levels"] = cast_all_levels(params.dig(:schedule, :all_levels))
          doc["weekdays"] = Array(doc["weekdays"].presence || doc["operating_days"]).map(&:to_i)
          doc["operating_days"] = doc["weekdays"]
          doc["ordinary_lesson_minutes"] = doc["ordinary_lesson_minutes"].to_i
          doc["transition_minutes"] = doc["transition_minutes"].to_i
          doc["combined_units"] = []
        end
      end

      def cast_all_levels(value)
        Array(value).flatten.map { |v| ActiveModel::Type::Boolean.new.cast(v) }.any?
      end
    end
  end
end
