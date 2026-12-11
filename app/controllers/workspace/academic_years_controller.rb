# frozen_string_literal: true

module Workspace
  class AcademicYearsController < BaseController
    include Workspace::SchoolScoped
    include Workspace::ModalRespondable
    include Workspace::BoundSessionDraftContext

    before_action -> { require_current_school! }
    before_action :set_year, only: %i[show edit update activate]

    def index
      return unless authorize_workspace!("academics.structure.manage")

      set_page!(title: "Academic years", breadcrumbs: [
        { label: "Home", path: workspace_path }, { label: "Academic years" }
      ])
      @years = scoped_relation(AcademicYear).includes(:academic_periods).order(starts_on: :desc)
      @suggested_name = Academics::PeriodPlanner.suggest_year_name(
        from_name: @years.first&.name
      )
      prepare_wizard!(step: "details")
    end

    def show
      return unless authorize_workspace!("academics.structure.manage")

      set_page!(title: @year.name, breadcrumbs: [
        { label: "Home", path: workspace_path },
        { label: "Academic years", path: workspace_academic_years_path },
        { label: @year.name }
      ])
      @periods = @year.academic_periods.order(:position, :starts_on)
      @period_breaks = @periods.each_cons(2).map do |a, b|
        gap = (b.starts_on - a.ends_on - 1).to_i
        { after: a, before: b, days: gap }
      end
      @period = @year.academic_periods.new(
        organisation: current_organisation,
        school: current_school,
        period_kind: Localization::EducationPacks.suggested_period_kind(current_school.country_code),
        status: "planned",
        position: @periods.size + 1
      )
      suggest_next_period!(@period)
    end

    def new
      return unless authorize_workspace!("academics.structure.manage")

      prepare_wizard!(step: params[:step].presence || "details")

      if modal_flow?
        render html: helpers.turbo_frame_tag("academic_year_wizard") {
          helpers.render(
            "workspace/academic_years/wizard",
            step: @step,
            draft: @draft,
            previous_year: @previous_year,
            suggested_kind: @suggested_kind,
            suggested_count: @suggested_count,
            modal: true
          )
        }, layout: false
      else
        set_page!(title: "Create academic year", breadcrumbs: [
          { label: "Home", path: workspace_path },
          { label: "Academic years", path: workspace_academic_years_path },
          { label: "Create" }
        ])
        render :new
      end
    end

    def create
      return unless authorize_workspace!("academics.structure.manage")

      @step = params.require(:step)
      draft_context = bound_session_draft_context(workflow: "academic_year")
      @draft = if @step == "review"
        Workspace::BoundSessionDraft.fetch_for_completion!(session, :academic_year_draft, context: draft_context)
      else
        year_draft_from_session.merge(step_attrs(@step))
      end

      unless @step == "review"
        Workspace::BoundSessionDraft.store!(session, :academic_year_draft, @draft, context: draft_context)
      end

      case @step
      when "details"
        if @draft["name"].blank? || @draft["starts_on"].blank? || @draft["ends_on"].blank?
          flash.now[:alert] = "Name, start date and end date are required."
          return render_wizard_step!("details", status: :unprocessable_entity)
        end
        @draft["periods"] = []
        Workspace::BoundSessionDraft.store!(session, :academic_year_draft, @draft, context: draft_context)
        prepare_structure_suggestions!
        Workspace::BoundSessionDraft.store!(session, :academic_year_draft, @draft, context: draft_context)
        render_wizard_step!("structure")
      when "structure"
        kind = params[:period_kind].presence || @draft["period_kind"]
        count = params[:period_count].presence || @draft["period_count"]
        @draft["period_kind"] = kind
        @draft["period_count"] = count
        if ActiveModel::Type::Boolean.new.cast(params[:regenerate_suggestions]) || @draft["periods"].blank?
          @draft["periods"] = Academics::PeriodPlanner.new(
            country_code: current_school.country_code,
            starts_on: Date.parse(@draft["starts_on"]),
            ends_on: Date.parse(@draft["ends_on"]),
            period_kind: kind,
            period_count: count
          ).drafts.map { |draft| period_draft_hash(draft) }
        else
          @draft["periods"] = Array(params[:periods]).map { |row| row.permit(:name, :period_kind, :position, :starts_on, :ends_on).to_h }
        end
        Workspace::BoundSessionDraft.store!(session, :academic_year_draft, @draft, context: draft_context)
        prepare_wizard!(step: "review")
        render_wizard_step!("review")
      when "review"
        creator = Academics::YearCreator.new(organisation: current_organisation, school: current_school, actor: current_user)
        year = creator.create!(
          name: @draft["name"],
          starts_on: @draft["starts_on"],
          ends_on: @draft["ends_on"],
          status: @draft["status"].presence || "draft",
          notes: @draft["notes"],
          periods: @draft["periods"] || [],
          mark_active: ActiveModel::Type::Boolean.new.cast(params[:mark_active])
        )
        audit!("academic_years.create", year, metadata: { "periods" => year.academic_periods.count })
        Workspace::BoundSessionDraft.clear!(session, :academic_year_draft)
        redirect_to workspace_academic_year_path(year), notice: "Academic year created."
      else
        redirect_to new_workspace_academic_year_path(step: "details", modal: (modal_flow? ? 1 : nil))
      end
    rescue Workspace::BoundSessionDraft::Stale => error
      Workspace::BoundSessionDraft.clear!(session, :academic_year_draft)
      redirect_to new_workspace_academic_year_path(step: "details", modal: (modal_flow? ? 1 : nil)), alert: error.message
    rescue Academics::YearCreator::Error, ArgumentError => error
      flash.now[:alert] = error.message
      prepare_wizard!(step: "review")
      if modal_flow? && params[:step] == "review"
        @years = scoped_relation(AcademicYear).includes(:academic_periods).order(starts_on: :desc)
        @year_dialog_open = true
        set_page!(title: "Academic years", breadcrumbs: [ { label: "Home", path: workspace_path }, { label: "Academic years" } ])
        return render :index, status: :unprocessable_entity
      end
      render_wizard_step!("review", status: :unprocessable_entity)
    end

    def edit
      return unless authorize_workspace!("academics.structure.manage")

      set_page!(title: "Edit #{@year.name}", breadcrumbs: [
        { label: "Home", path: workspace_path },
        { label: @year.name, path: workspace_academic_year_path(@year) },
        { label: "Edit" }
      ])
    end

    def update
      return unless authorize_workspace!("academics.structure.manage")

      Academics::AcademicYearLifecycle.new(
        organisation: current_organisation,
        school: current_school,
        actor: current_user
      ).update_attributes!(@year, year_params)
      audit!("academic_years.update", @year)
      redirect_to workspace_academic_year_path(@year), notice: "Academic year updated."
    rescue Academics::AcademicYearLifecycle::Error => error
      flash.now[:alert] = error.message
      render :edit, status: :unprocessable_entity
    end

    def activate
      return unless authorize_workspace!("academics.structure.manage")

      Academics::AcademicYearLifecycle.new(
        organisation: current_organisation,
        school: current_school,
        actor: current_user
      ).activate!(@year, archive_others: true)
      audit!("academic_years.activate", @year)
      redirect_to workspace_academic_year_path(@year), notice: "Marked as the current academic year."
    rescue Academics::AcademicYearLifecycle::Error => error
      redirect_to workspace_academic_year_path(@year), alert: error.message
    end

    private

    def set_year
      @year = scoped_relation(AcademicYear).find(params[:id])
    rescue ActiveRecord::RecordNotFound
      redirect_to workspace_academic_years_path, alert: "Academic year not found."
    end

    def year_params
      params.require(:academic_year).permit(:name, :starts_on, :ends_on, :notes)
    end


    def year_draft_from_session
      Workspace::BoundSessionDraft.load!(
        session,
        :academic_year_draft,
        context: bound_session_draft_context(workflow: "academic_year")
      )
    end

    def step_attrs(step)
      case step.to_s
      when "details"
        params.fetch(:academic_year, {}).permit(:name, :starts_on, :ends_on, :notes).to_h

      else
        {}
      end
    end

    def prepare_wizard!(step:)
      @step = step
      @draft = year_draft_from_session
      @suggested_kind = Localization::EducationPacks.suggested_period_kind(current_school.country_code)
      @suggested_count = Localization::EducationPacks.suggested_period_count(current_school.country_code)
      @previous_year = scoped_relation(AcademicYear).order(starts_on: :desc).first
      prepare_structure_suggestions! if @step == "structure" || @draft["periods"].present?
    end

    def prepare_structure_suggestions!
      @draft ||= year_draft_from_session
      @suggested_kind ||= Localization::EducationPacks.suggested_period_kind(current_school.country_code)
      @suggested_count ||= Localization::EducationPacks.suggested_period_count(current_school.country_code)
      @previous_year ||= scoped_relation(AcademicYear).order(starts_on: :desc).first
      if @draft["starts_on"].present? && @draft["ends_on"].present? && @draft["periods"].blank?
        @draft["periods"] = Academics::PeriodPlanner.new(
          country_code: current_school.country_code,
          starts_on: Date.parse(@draft["starts_on"]),
          ends_on: Date.parse(@draft["ends_on"]),
          period_kind: @draft["period_kind"] || @suggested_kind,
          period_count: @draft["period_count"] || @suggested_count
        ).drafts.map { |draft| period_draft_hash(draft) }
      end
    rescue ArgumentError
      @draft["periods"] ||= []
    end

    def period_draft_hash(draft)
      {
        "name" => draft.name,
        "period_kind" => draft.period_kind,
        "position" => draft.position,
        "starts_on" => draft.starts_on.iso8601,
        "ends_on" => draft.ends_on.iso8601,
        "break_days_before" => draft.break_days_before
      }
    end

    def render_wizard_step!(step, status: :ok)
      prepare_wizard!(step: step)
      if modal_flow?
        render html: helpers.turbo_frame_tag("academic_year_wizard") {
          helpers.render(
            "workspace/academic_years/wizard",
            step: @step,
            draft: @draft,
            previous_year: @previous_year,
            suggested_kind: @suggested_kind,
            suggested_count: @suggested_count,
            modal: true
          )
        }, layout: false, status: status
      else
        set_page!(title: "Create academic year", breadcrumbs: [
          { label: "Home", path: workspace_path },
          { label: "Academic years", path: workspace_academic_years_path },
          { label: "Create" }
        ])
        render :new, status: status
      end
    end

    def suggest_next_period!(period)
      last = @year.academic_periods.order(:position, :starts_on).last
      return unless last

      period.name = next_period_name(last)
      period.period_kind = last.period_kind
      period.starts_on = last.ends_on + 1
      span = (last.ends_on - last.starts_on).to_i
      period.ends_on = [ period.starts_on + span, @year.ends_on ].min
    end

    def next_period_name(last)
      if last.name =~ /(\d+)\s*\z/
        last.name.sub(/\d+\s*\z/, (Regexp.last_match(1).to_i + 1).to_s)
      else
        "#{last.period_kind.to_s.humanize} #{last.position.to_i + 1}"
      end
    end
  end
end
