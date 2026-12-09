# frozen_string_literal: true

module Workspace
  class GuardiansController < BaseController
    include Workspace::SchoolScoped

    before_action -> { require_current_school! }
    before_action :set_guardian, only: %i[show edit update]

    def index
      return unless authorize_workspace!("people.guardians.manage")
      set_page!(title: "Parents & guardians", breadcrumbs: [
        { label: "Home", path: workspace_path }, { label: "Parents & guardians" }
      ])
      scope = scoped_relation(Guardian)
      scope = scope.search(params[:q]) if params[:q].present?
      @guardians = scope.order(:display_name).limit(100)
      @guardian = Guardian.new(organisation: current_organisation, school: current_school, status: "active")
    end

    def show
      return unless authorize_workspace!("people.guardians.manage")
      set_page!(title: @guardian.display_name, breadcrumbs: [
        { label: "Home", path: workspace_path },
        { label: "Parents & guardians", path: workspace_guardians_path },
        { label: @guardian.display_name }
      ])
      @relationships = @guardian.guardian_relationships.includes(:student).active
    end

    def new
      return unless authorize_workspace!("people.guardians.manage")
      set_page!(title: "Add guardian", breadcrumbs: [
        { label: "Home", path: workspace_path },
        { label: "Parents & guardians", path: workspace_guardians_path },
        { label: "Add" }
      ])
      @guardian = Guardian.new(organisation: current_organisation, school: current_school, status: "active")
    end

    def create
      return unless authorize_workspace!("people.guardians.manage")
      @guardian = Guardian.new(guardian_params.merge(organisation: current_organisation, school: current_school))
      if @guardian.save
        audit!("guardians.create", @guardian)
        redirect_to workspace_guardian_path(@guardian), notice: "Guardian created."
      else
        flash.now[:alert] = @guardian.errors.full_messages.to_sentence
        render :new, status: :unprocessable_entity
      end
    end

    def edit
      return unless authorize_workspace!("people.guardians.manage")
      set_page!(title: "Edit #{@guardian.display_name}", breadcrumbs: [
        { label: "Home", path: workspace_path },
        { label: @guardian.display_name, path: workspace_guardian_path(@guardian) },
        { label: "Edit" }
      ])
    end

    def update
      return unless authorize_workspace!("people.guardians.manage")
      if @guardian.update(guardian_params)
        audit!("guardians.update", @guardian)
        redirect_to workspace_guardian_path(@guardian), notice: "Guardian updated."
      else
        flash.now[:alert] = @guardian.errors.full_messages.to_sentence
        render :edit, status: :unprocessable_entity
      end
    end

    private

    def set_guardian
      @guardian = scoped_relation(Guardian).find(params[:id])
    rescue ActiveRecord::RecordNotFound
      redirect_to workspace_guardians_path, alert: "Guardian not found."
    end

    def guardian_params
      params.require(:guardian).permit(:display_name, :given_name, :family_name, :contact_phone_e164, :contact_email, :status, :notes)
    end
  end
end
