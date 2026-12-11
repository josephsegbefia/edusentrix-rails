# frozen_string_literal: true

module Workspace
  class CampusesController < BaseController
    include Workspace::SchoolScoped
    include Workspace::ModalRespondable
    before_action :set_campus, only: %i[show edit update]

    def index
      return unless authorize_workspace!("campuses.manage")

      set_page!(title: "Campuses", breadcrumbs: [ { label: "Home", path: workspace_path }, { label: "Campuses" } ])
      @directory = Institutions::CampusDirectory.new(scope: visible_campuses, params: params)
      @schools = visible_schools.order(:display_name)
      @can_manage = workspace_gate.allow?("campuses.manage")
      @campus = Campus.new(school: current_school)
    end

    def show
      return unless authorize_workspace!("campuses.manage")

      set_profile_page!
    end

    def new
      return unless authorize_workspace!("campuses.manage")

      set_page!(title: "Add campus", breadcrumbs: [
        { label: "Home", path: workspace_path },
        { label: "Campuses", path: workspace_campuses_path },
        { label: "Add campus" }
      ])
      @campus = Campus.new(school: current_school)
      @schools = visible_schools.order(:display_name)
    end

    def create
      return unless authorize_workspace!("campuses.manage")

      school = visible_schools.find(params.require(:campus).require(:school_id))
      @campus = Institutions::CampusManager.new(actor: current_user, membership: current_membership)
                                           .create!(school: school, attributes: campus_params.to_h.symbolize_keys)
      redirect_to workspace_campus_path(@campus), notice: "Campus created."
    rescue Institutions::CampusManager::Error, Authorization::Denied, ActiveRecord::RecordInvalid, ActiveRecord::RecordNotFound, ActionController::ParameterMissing => error
      @campus_error = error.message
      @schools = visible_schools.order(:display_name)
      @campus = error.is_a?(ActiveRecord::RecordInvalid) && error.record.is_a?(Campus) ? error.record : Campus.new(params.fetch(:campus, ActionController::Parameters.new).permit(:display_name, :location_label, :contact_email, :contact_phone_e164, :address_line, :school_id))
      if modal_flow?
        @directory = Institutions::CampusDirectory.new(scope: visible_campuses, params: params)
        @can_manage = workspace_gate.allow?("campuses.manage")
        @add_campus_open = true
        set_page!(title: "Campuses", breadcrumbs: [ { label: "Home", path: workspace_path }, { label: "Campuses" } ])
        render :index, status: :unprocessable_entity
      else
        render :new, status: :unprocessable_entity
      end
    end

    def edit
      return unless authorize_workspace!("campuses.manage")

      set_page!(title: "Edit campus", breadcrumbs: [
        { label: "Home", path: workspace_path },
        { label: @campus.display_name, path: workspace_campus_path(@campus) },
        { label: "Edit" }
      ])
      @schools = visible_schools
    end

    def update
      return unless authorize_workspace!("campuses.manage")

      Institutions::CampusManager.new(actor: current_user, membership: current_membership)
                                 .update!(@campus, campus_params.to_h.symbolize_keys)
      redirect_to workspace_campus_path(@campus), notice: "Campus updated."
    rescue Institutions::CampusManager::Error, Authorization::Denied, ActiveRecord::RecordInvalid => error
      @campus_error = error.message
      if modal_flow?
        @campus_form = @campus
        @campus = visible_campuses.includes(:school).find(@campus.id)
        @campus_modal_open = true
        set_profile_page!
        render :show, status: :unprocessable_entity
      else
        @schools = visible_schools
        render :edit, status: :unprocessable_entity
      end
    end

    private

    def set_profile_page!
      set_page!(title: @campus.display_name, breadcrumbs: [
        { label: "Home", path: workspace_path },
        { label: "Campuses", path: workspace_campuses_path },
        { label: @campus.display_name }
      ])
    end

    def set_campus
      @campus = visible_campuses.includes(:school).find(params[:id])
      authorize_scoped_record!(@campus)
    rescue ActiveRecord::RecordNotFound
      redirect_to workspace_campuses_path, alert: "Campus not found in your context."
    end

    def visible_schools
      if current_membership.scope_type == "organisation"
        current_organisation.schools.active
      else
        current_organisation.schools.where(id: current_school&.id)
      end
    end

    def visible_campuses
      scope = scoped_relation(Campus)
      return scope if current_membership.scope_type == "organisation"

      scope.where(school_id: visible_schools.select(:id))
    end

    def campus_params
      params.require(:campus).permit(
        :display_name, :location_label, :contact_email, :contact_phone_e164, :address_line, :school_id
      )
    end
  end
end
