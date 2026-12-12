# frozen_string_literal: true

module Workspace
  module SchoolWeek
    class SetupController < BaseController
      before_action :require_manage!, except: %i[show]
      before_action :load_session, except: %i[create]

      def show
        redirect_to workspace_school_week_root_path, alert: "No setup in progress." and return unless @session
        integrity = adaptive_flow.ensure_draft_integrity!(@session)
        @session.reload
        @draft_recovery = integrity if integrity[:repaired]
        prepare_question!
        if @draft_recovery
          @validation_findings = @draft_recovery[:findings]
          @answer = adaptive_flow.answer_value(@session, @question.key)
          # Keep findings in the question card only — avoid a sticky flash that
          # remains after the administrator corrects the live inputs.
        end
        consume_resume_flag!
      end

      def create
        # ED2-07S-R1: questionnaire is recovery-only. New schedules use the visual quick-create path.
        unfinished = SchedulingSetupSession.open_for(current_school, current_user).order(updated_at: :desc).first
        if unfinished
          redirect_to workspace_school_week_root_path,
                      notice: "You have an unfinished draft. Use Resume unfinished draft to open it in the visual editor."
        else
          redirect_to new_workspace_school_week_schedule_path
        end
      end

      def update
        question = params.require(:question)
        value = extract_value(question)
        @session = adaptive_flow.answer!(
          @session,
          question: question,
          value: value,
          expected_updated_at: params[:expected_updated_at]
        )

        if @session.current_question == "q.confirm" || question == "q.review" && params[:commit].to_s.include?("Confirm")
          return confirm_flow!
        end

        respond_to do |format|
          format.turbo_stream { prepare_question!; render :update }
          format.html { redirect_to workspace_school_week_setup_path }
        end
      rescue Scheduling::SetupSessionService::StaleSubmission
        redirect_to workspace_school_week_setup_path, alert: "This draft was updated elsewhere. Review your answers and try again."
      rescue Scheduling::AdaptiveFlow::AnswerInvalid => e
        @session.reload
        @validation_findings = e.findings
        @submitted_answer = e.value
        flash.now[:alert] = e.message
        prepare_question!(overrides: { e.question.to_s => e.value }, answer_override: e.value)
        respond_to do |format|
          format.turbo_stream { render :update, status: :unprocessable_entity }
          format.html { render :show, status: :unprocessable_entity }
        end
      rescue ArgumentError => e
        flash.now[:alert] = e.message
        prepare_question!
        render :show, status: :unprocessable_entity
      end

      def back
        adaptive_flow.go_back!(@session)
        redirect_to workspace_school_week_setup_path
      end

      def preview
        @flow = adaptive_flow
        overrides = preview_overrides
        @preview = @flow.preview(@session, overrides: overrides)
        @sequence = params[:sequence].to_i
        @week_progress = @preview[:week_progress]
        respond_to do |format|
          format.turbo_stream
          format.html { render partial: "workspace/school_week/setup/preview_panel", locals: preview_locals }
        end
      end

      def confirm
        require_confirm!
        confirm_flow!
      end

      def exit
        redirect_to workspace_school_week_root_path, notice: "Your school week draft is saved. You can continue anytime."
      end

      def edit_answer
        key = params.require(:question)
        adaptive_flow.jump_to!(@session, key)
        redirect_to workspace_school_week_setup_path
      end

      private

      def load_session
        @session = SchedulingSetupSession.open_for(current_school, current_user).order(updated_at: :desc).first
        @session ||= SchedulingSetupSession.find_by(id: params[:id] || params[:setup_id], school_id: current_school.id, actor_id: current_user.id)
      end

      def prepare_question!(overrides: {}, answer_override: nil)
        @flow = adaptive_flow
        @question = @flow.current_question(@session)
        @answer = answer_override.nil? ? @flow.answer_value(@session, @question.key) : answer_override
        @preview = @flow.preview(@session, overrides: overrides)
        @week_progress = @preview[:week_progress]
        @campuses = current_school.campuses.order(:display_name).to_a
        @levels = current_school.education_levels.where(status: "active").order(:position, :name).to_a
        @classes = current_school.class_sections.where(status: "active").order(:name).to_a
      end

      def extract_value(question)
        case question
        when "q.approach", "q.reuse_or_new", "q.routine_name",
             "q.help_same_times", "q.help_same_duration", "q.help_different_groups", "q.approach_recommend"
          params[:value]
        when "q.operating_days", "q.group_weekdays"
          params[:value] || params[:days]
        when "q.scope"
          {
            "campus_id" => params.dig(:scope, :campus_id),
            "education_level_ids" => Array(params.dig(:scope, :education_level_ids)).reject(&:blank?),
            "class_section_ids" => Array(params.dig(:scope, :class_section_ids)).reject(&:blank?),
            "shift_key" => params.dig(:scope, :shift_key),
            "all_levels" => ActiveModel::Type::Boolean.new.cast(params.dig(:scope, :all_levels))
          }
        when "q.opens_closes"
          { "opens_at" => params[:opens_at], "closes_at" => params[:closes_at] }
        when "q.arrival_dismissal"
          {
            "arrival_starts_at" => params[:arrival_starts_at],
            "arrival_ends_at" => params[:arrival_ends_at],
            "dismissal_starts_at" => params[:dismissal_starts_at],
            "dismissal_ends_at" => params[:dismissal_ends_at],
            "same_as_open" => params[:same_as_open]
          }
        when "q.teaching_bounds"
          {
            "starts_at" => params[:starts_at],
            "ends_at" => params[:ends_at],
            "period_count" => params[:period_count].presence&.to_i
          }
        when "q.ordinary_duration", "q.transition"
          if params[:value] == "custom"
            { "minutes" => params[:custom_minutes].to_i }
          else
            { "minutes" => params[:value].to_i }
          end
        when "q.morning_activities", "q.closing_activities"
          parse_activity_list(params)
        when "q.breaks_meals"
          parse_breaks_meals(params)
        when "q.flexible_windows"
          Array(params[:windows]).map { |w|
            {
              "starts_at" => w[:starts_at] || w["starts_at"],
              "ends_at" => w[:ends_at] || w["ends_at"],
              "label" => w[:label] || w["label"] || "Teaching window"
            }
          }
        when "q.double_periods"
          # Structural combines are a Timetable responsibility — never accept Core combine intent.
          mode = (params[:mode] || params[:value]).to_s
          mode = "later" unless mode.in?(%w[keep later])
          { "mode" => mode, "units" => [] }
        when "q.free_time"
          { "choice" => params[:value], "details" => params[:details] }
        when "q.review", "q.confirm"
          true
        else
          params[:value] || params.to_unsafe_h.except("controller", "action", "authenticity_token", "question", "expected_updated_at", "commit", "sequence")
        end
      end

      def parse_activity_list(params)
        if params[:value] == "none" || params[:none] == "1"
          { "items" => [] }
        else
          {
            "items" => Array(params[:items]).map { |i|
              {
                "classification" => i[:classification] || i["classification"] || "custom",
                "label" => i[:label] || i["label"],
                "starts_at" => i[:starts_at] || i["starts_at"],
                "ends_at" => i[:ends_at] || i["ends_at"],
                "duration_minutes" => (i[:duration_minutes] || i["duration_minutes"]).presence&.to_i
              }
            }.reject { |i| i["starts_at"].blank? && i["label"].blank? }
          }
        end
      end

      def parse_breaks_meals(params)
        {
          "items" => Array(params[:items]).map { |i|
            {
              "classification" => i[:classification] || i["classification"] || "break",
              "label" => i[:label] || i["label"],
              "placement" => i[:placement] || i["placement"] || "fixed",
              "starts_at" => i[:starts_at] || i["starts_at"],
              "ends_at" => i[:ends_at] || i["ends_at"],
              "duration_minutes" => (i[:duration_minutes] || i["duration_minutes"]).presence&.to_i,
              "after_period" => (i[:after_period] || i["after_period"]).presence&.to_i
            }
          }.reject { |i| i["label"].blank? && i["starts_at"].blank? && i["after_period"].blank? }
        }
      end

      # Live preview posts the question form (not a nested overrides hash).
      def preview_overrides
        if params[:overrides].present?
          raw = params[:overrides]
          return raw.to_unsafe_h if raw.respond_to?(:to_unsafe_h)
          return raw.stringify_keys if raw.respond_to?(:stringify_keys)
        end

        question = params[:question].presence
        return {} if question.blank?

        { question => extract_value(question) }
      rescue StandardError
        {}
      end

      def preview_locals
        {
          preview: @preview,
          session: @session,
          sequence: @sequence
        }
      end

      def consume_resume_flag!
        return unless ActiveModel::Type::Boolean.new.cast(@session.metadata["resumed"])

        @show_resume_note = true
        @session.update!(metadata: @session.metadata.merge("resumed" => false))
      end

      def confirm_flow!
        result = adaptive_flow.confirm_current_group!(@session)
        if result[:status] == "continue"
          redirect_to workspace_school_week_setup_path,
                      notice: "Saved #{result[:routine].name}. Let's set up the remaining days."
        else
          redirect_to workspace_school_week_root_path,
                      notice: "Your school week is ready."
        end
      rescue ArgumentError, Scheduling::RoutineLifecycle::InvalidState, Scheduling::RoutineLifecycle::StaleRevision => e
        redirect_to workspace_school_week_setup_path, alert: e.message
      end
    end
  end
end
