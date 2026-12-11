# frozen_string_literal: true

module Workspace
  class GuardiansController < BaseController
    include Workspace::SchoolScoped
    include Workspace::ModalRespondable

    PER_PAGE = 24

    before_action -> { require_current_school! }
    before_action :set_guardian, only: %i[show edit update link_student student_relationship archive_student_relationship]

    def index
      return unless authorize_workspace!("people.guardians.manage")
      set_page!(title: "Parents & guardians", breadcrumbs: [
        { label: "Home", path: workspace_path }, { label: "Parents & guardians" }
      ])
      load_directory!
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
      @students = scoped_relation(Student).active.order(:family_name, :given_name, :id).limit(50)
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
        if modal_flow?
          load_directory!
          @guardian_modal_open = true
          set_page!(title: "Parents & guardians", breadcrumbs: [ { label: "Home", path: workspace_path }, { label: "Parents & guardians" } ])
          render :index, status: :unprocessable_entity
        else
          flash.now[:alert] = @guardian.errors.full_messages.to_sentence
          render :new, status: :unprocessable_entity
        end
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

    def link_student
      return unless authorize_workspace!("people.guardians.manage")
      student = scoped_relation(Student).find(params.require(:student_id))
      authorize_scoped_record!(student)
      relationship = guardian_relationship_manager.link_existing!(
        student: student,
        guardian: @guardian,
        **guardian_relationship_attrs
      )
      audit!("guardians.link_student", @guardian, metadata: { "student_id" => student.id, "relationship_id" => relationship.id })
      redirect_to workspace_guardian_path(@guardian), notice: "Student linked."
    rescue People::GuardianRelationshipManager::Error, ActiveRecord::RecordNotFound => error
      redirect_to workspace_guardian_path(@guardian), alert: error.message
    end

    def student_relationship
      return unless authorize_workspace!("people.guardians.manage")
      relationship = @guardian.guardian_relationships.find(params.require(:relationship_id))
      authorize_scoped_record!(relationship)
      guardian_relationship_manager.update_relationship!(relationship: relationship, attrs: guardian_relationship_attrs)
      audit!("guardians.student_relationship.update", relationship)
      redirect_to workspace_guardian_path(@guardian), notice: "Relationship updated."
    rescue People::GuardianRelationshipManager::Error, ActiveRecord::RecordNotFound => error
      redirect_to workspace_guardian_path(@guardian), alert: error.message
    end

    def archive_student_relationship
      return unless authorize_workspace!("people.guardians.manage")
      relationship = @guardian.guardian_relationships.find(params.require(:relationship_id))
      authorize_scoped_record!(relationship)
      guardian_relationship_manager.remove_relationship!(relationship: relationship)
      audit!("guardians.student_relationship.archive", relationship)
      redirect_to workspace_guardian_path(@guardian), notice: "Student link archived."
    rescue People::GuardianRelationshipManager::Error, ActiveRecord::RecordNotFound => error
      redirect_to workspace_guardian_path(@guardian), alert: error.message
    end

    private

    def guardian_relationship_manager
      People::GuardianRelationshipManager.new(organisation: current_organisation, school: current_school, actor: current_user)
    end

    def guardian_relationship_attrs
      boolean = ActiveModel::Type::Boolean.new
      {
        relationship_type: params[:relationship_type].presence || "parent",
        legal_guardian: boolean.cast(params[:legal_guardian]),
        emergency_contact: boolean.cast(params[:emergency_contact]),
        financial_responsibility: boolean.cast(params[:financial_responsibility]),
        portal_access_authorized: boolean.cast(params[:portal_access_authorized])
      }
    end

    def load_directory!
      base = scoped_relation(Guardian)
      @q = params[:q].to_s.strip.presence
      @status = params[:status].presence_in(Guardian::STATUSES)
      @view = params[:view] == "table" ? "table" : "cards"
      scope = @q ? base.search(@q) : base
      scope = scope.where(status: @status) if @status
      @total_count = scope.count
      @total_pages = [ (@total_count + PER_PAGE - 1) / PER_PAGE, 1 ].max
      @page = params[:page].to_i.clamp(1, @total_pages)
      @directory_params = { q: @q, status: @status, view: @view }.compact_blank
      @guardians = scope.order(:display_name, :id).offset((@page - 1) * PER_PAGE).limit(PER_PAGE).to_a
      relationships = GuardianRelationship.active.where(school_id: current_school.id)
      @linked_counts = relationships.where(guardian_id: @guardians.map(&:id)).group(:guardian_id).count
      @guardian_stats = [
        { label: "Total guardians", value: base.count, hint: "All school contact records", icon: "users-round", tone: :violet },
        { label: "Active", value: base.active.count, hint: "Current guardian records", icon: "check-square", tone: :blue },
        { label: "Linked to students", value: base.where(id: relationships.select(:guardian_id)).count, hint: "With an active student relationship", icon: "graduation-cap", tone: :amber },
        { label: "Contact details", value: base.where("NULLIF(TRIM(contact_phone_e164), '') IS NOT NULL OR NULLIF(TRIM(contact_email), '') IS NOT NULL").count, hint: "With a phone number or email", icon: "contact-round", tone: :cyan }
      ]
    end

    def set_guardian
      @guardian = scoped_relation(Guardian).find(params[:id])
      authorize_scoped_record!(@guardian)
    rescue ActiveRecord::RecordNotFound
      redirect_to workspace_guardians_path, alert: "Guardian not found."
    end

    def guardian_params
      params.require(:guardian).permit(:display_name, :given_name, :family_name, :contact_phone_e164, :contact_email, :status, :notes)
    end
  end
end
