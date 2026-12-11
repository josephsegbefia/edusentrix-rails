# frozen_string_literal: true

module Workspace
  class AcademicPeriodsController < BaseController
    include Workspace::SchoolScoped

    before_action -> { require_current_school! }
    before_action :set_year, only: %i[new create]
    before_action :set_period, only: %i[edit update mark_current complete archive]

    def new
      return unless authorize_workspace!("academics.structure.manage")

      set_page!(title: "Add period", breadcrumbs: [
        { label: "Home", path: workspace_path },
        { label: @year.name, path: workspace_academic_year_path(@year) },
        { label: "Add period" }
      ])
      @period = @year.academic_periods.new(
        organisation: current_organisation,
        school: current_school,
        period_kind: Localization::EducationPacks.suggested_period_kind(current_school.country_code),
        status: "planned",
        position: @year.academic_periods.count + 1
      )
      suggest_from_previous!(@period)
    end

    def create
      return unless authorize_workspace!("academics.structure.manage")

      @period = @year.academic_periods.new(period_params.merge(
        organisation: current_organisation,
        school: current_school,
        status: "planned"
      ))
      if (period_errors = validate_period_in_year!(@period)).any?
        @period.errors.add(:base, period_errors.to_sentence)
        flash.now[:alert] = @period.errors.full_messages.to_sentence
        render :new, status: :unprocessable_entity
      elsif @period.save
        audit!("academic_periods.create", @period)
        redirect_to workspace_academic_year_path(@year), notice: "Period created."
      else
        flash.now[:alert] = @period.errors.full_messages.to_sentence
        render :new, status: :unprocessable_entity
      end
    end

    def edit
      return unless authorize_workspace!("academics.structure.manage")

      set_page!(title: "Edit period", breadcrumbs: [
        { label: "Home", path: workspace_path },
        { label: @period.academic_year.name, path: workspace_academic_year_path(@period.academic_year) },
        { label: "Edit period" }
      ])
    end

    def update
      return unless authorize_workspace!("academics.structure.manage")

      @period.assign_attributes(period_params)
      if (period_errors = validate_period_in_year!(@period)).any?
        @period.errors.add(:base, period_errors.to_sentence)
        flash.now[:alert] = @period.errors.full_messages.to_sentence
        render :edit, status: :unprocessable_entity
      elsif @period.save
        audit!("academic_periods.update", @period)
        redirect_to workspace_academic_year_path(@period.academic_year), notice: "Period updated."
      else
        flash.now[:alert] = @period.errors.full_messages.to_sentence
        render :edit, status: :unprocessable_entity
      end
    end

    def mark_current
      return unless authorize_workspace!("academics.structure.manage")

      ActiveRecord::Base.transaction do
        AcademicPeriod.where(academic_year_id: @period.academic_year_id, status: "current").where.not(id: @period.id).find_each do |other|
          other.update!(status: "completed")
        end
        @period.update!(status: "current")
      end
      audit!("academic_periods.mark_current", @period)
      redirect_to workspace_academic_year_path(@period.academic_year), notice: "#{@period.name} is now current."
    end

    def complete
      return unless authorize_workspace!("academics.structure.manage")

      @period.update!(status: "completed")
      audit!("academic_periods.complete", @period)
      redirect_to workspace_academic_year_path(@period.academic_year), notice: "#{@period.name} marked complete."
    end

    def archive
      return unless authorize_workspace!("academics.structure.manage")

      @period.update!(status: "archived")
      audit!("academic_periods.archive", @period)
      redirect_to workspace_academic_year_path(@period.academic_year), notice: "#{@period.name} archived."
    end

    private

    def set_year
      @year = scoped_relation(AcademicYear).find(params[:academic_year_id])
    end

    def set_period
      @period = scoped_relation(AcademicPeriod).find(params[:id])
    end

    def period_params
      params.require(:academic_period).permit(:name, :period_kind, :position, :starts_on, :ends_on)
    end

    def validate_period_in_year!(period)
      year = period.academic_year
      return [] if period.starts_on.blank? || period.ends_on.blank?

      siblings = year.academic_periods.where.not(id: period.id).order(:position, :starts_on)
      rows = siblings.map { |row| Academics::PeriodPlanner.period_row_from(row) }
      rows << Academics::PeriodPlanner.period_row_from(period)
      Academics::PeriodPlanner.validate_rows(rows, year_starts: year.starts_on, year_ends: year.ends_on)
    end

    def suggest_from_previous!(period)
      last = @year.academic_periods.order(:position, :starts_on).last
      return unless last

      period.name = if last.name =~ /(\d+)\s*\z/
        last.name.sub(/\d+\s*\z/, (Regexp.last_match(1).to_i + 1).to_s)
      else
        "#{last.period_kind.to_s.humanize} #{last.position.to_i + 1}"
      end
      period.period_kind = last.period_kind
      period.starts_on = last.ends_on + 1
      span = (last.ends_on - last.starts_on).to_i
      period.ends_on = [ period.starts_on + span, @year.ends_on ].min
    end
  end
end
