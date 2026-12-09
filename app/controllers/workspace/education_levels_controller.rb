# frozen_string_literal: true

module Workspace
  class EducationLevelsController < BaseController
    include Workspace::SchoolScoped

    before_action -> { require_current_school! }

    def index
      return unless authorize_workspace!("academics.structure.manage")

      set_page!(title: "Education levels", breadcrumbs: [
        { label: "Home", path: workspace_path }, { label: "Education levels" }
      ])
      @configurator = Institutions::EducationLevelConfigurator.new(school: current_school)
      @configured = scoped_relation(EducationLevel).ordered.includes(:school)
      @templates_by_band = @configurator.templates_by_band
    end

    def configure
      return unless authorize_workspace!("academics.structure.manage")

      configurator = Institutions::EducationLevelConfigurator.new(school: current_school)
      keys = Array(params[:level_keys])
      if params[:band].present? && ActiveModel::Type::Boolean.new.cast(params[:select_band])
        keys = configurator.templates.select { |level| level.band == params[:band] }.map(&:key)
      end
      activated = configurator.activate!(selected_keys: keys)
      activated.each { |level| audit!("education_levels.activate", level) }
      redirect_to workspace_education_levels_path, notice: "#{activated.size} education level(s) configured."
    rescue Institutions::EducationLevelConfigurator::Error => error
      redirect_to workspace_education_levels_path, alert: error.message
    end

    def create_custom
      return unless authorize_workspace!("academics.structure.manage")

      level = Institutions::EducationLevelConfigurator.new(school: current_school)
        .create_custom!(name: params.require(:name), band: params[:band].presence || "other")
      audit!("education_levels.create", level)
      redirect_to workspace_education_levels_path, notice: "Custom level added."
    rescue Institutions::EducationLevelConfigurator::Error, ActionController::ParameterMissing => error
      redirect_to workspace_education_levels_path, alert: error.message
    end

    def archive
      return unless authorize_workspace!("academics.structure.manage")

      level = scoped_relation(EducationLevel).find(params[:id])
      Institutions::EducationLevelConfigurator.new(school: current_school).archive!(level)
      audit!("education_levels.archive", level)
      redirect_to workspace_education_levels_path, notice: "#{level.name} archived."
    rescue Institutions::EducationLevelConfigurator::Error, ActiveRecord::RecordNotFound => error
      redirect_to workspace_education_levels_path, alert: error.message
    end

    # Deprecated alias kept for old tests/bookmarks — requires explicit keys now.
    def seed
      redirect_to workspace_education_levels_path, alert: "Choose the levels your school offers, then confirm. Full-pack auto-sync is disabled."
    end
  end
end
