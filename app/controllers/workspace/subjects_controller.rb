# frozen_string_literal: true

module Workspace
  class SubjectsController < BaseController
    include Workspace::SchoolScoped
    include Workspace::ModalRespondable

    before_action -> { require_current_school! }
    before_action :set_subject, only: %i[show edit update offer assign]

    def index
      return unless authorize_workspace!("academics.structure.manage")

      set_page!(title: "Subjects", breadcrumbs: [
        { label: "Home", path: workspace_path }, { label: "Subjects" }
      ])
      load_directory!
      @subject = Subject.new(organisation: current_organisation, school: current_school, status: "active")
      load_offerings_wizard!
    end

    def export
      return unless authorize_workspace!("exports.run")

      load_directory!
      csv = Academics::SubjectCsvExporter.new(directory: @directory).call
      filename = "subjects-#{current_school.id}-#{Time.zone.today.iso8601}.csv"
      send_data csv, filename: filename, type: "text/csv", disposition: "attachment"
    end

    def show
      return unless authorize_workspace!("academics.structure.manage")

      set_page!(title: @subject.name, breadcrumbs: [
        { label: "Home", path: workspace_path },
        { label: "Subjects", path: workspace_subjects_path },
        { label: @subject.name }
      ])
      @offerings = @subject.subject_offerings.includes(:academic_year, :education_level, :class_section)
      @years = scoped_relation(AcademicYear).order(starts_on: :desc)
      @levels = scoped_relation(EducationLevel).active.ordered
      @classes = scoped_relation(ClassSection).active.order(:name)
      @teachers = scoped_relation(StaffMember).active.teachers.order(:display_name)
      @assignments = TeachingAssignment.where(school_id: current_school.id, subject_id: @subject.id).includes(:staff_member, :class_section, :academic_year)
    end

    def new
      return unless authorize_workspace!("academics.structure.manage")

      set_page!(title: "Add subject", breadcrumbs: [
        { label: "Home", path: workspace_path },
        { label: "Subjects", path: workspace_subjects_path },
        { label: "Add" }
      ])
      @subject = Subject.new(organisation: current_organisation, school: current_school, status: "active")
    end

    def create
      return unless authorize_workspace!("academics.structure.manage")

      @subject = Subject.new(subject_params.merge(organisation: current_organisation, school: current_school))
      if @subject.save
        audit!("subjects.create", @subject)
        redirect_to workspace_subject_path(@subject), notice: "Subject created."
      else
        if modal_flow?
          load_directory!
          load_offerings_wizard!
          @subject_dialog_open = true
          set_page!(title: "Subjects", breadcrumbs: [ { label: "Home", path: workspace_path }, { label: "Subjects" } ])
          render :index, status: :unprocessable_entity
        else
          flash.now[:alert] = @subject.errors.full_messages.to_sentence
          render :new, status: :unprocessable_entity
        end
      end
    end

    def curriculum
      return unless authorize_workspace!("academics.structure.manage")

      set_page!(title: "Set up subject offerings", breadcrumbs: [
        { label: "Home", path: workspace_path },
        { label: "Subjects", path: workspace_subjects_path },
        { label: "Set up offerings" }
      ])
      load_offerings_wizard!
    end

    def curriculum_create
      return unless authorize_workspace!("academics.structure.manage")

      year = scoped_relation(AcademicYear).find(params.require(:academic_year_id))
      setup = Academics::SubjectOfferingsSetup.new(organisation: current_organisation, school: current_school)
      result = setup.call!(
        academic_year: year,
        education_level_ids: Array(params[:education_level_ids]),
        subject_names: Array(params[:subject_names]),
        custom_subjects: Array(params[:custom_subjects]),
        assign_to_classes: params[:assign_to_classes]
      )

      result.subjects_created.each { |subject| audit!("subjects.create", subject, metadata: { "offerings_setup" => true }) }
      result.offerings_created.each { |offering| audit!("subject_offerings.create", offering, metadata: { "offerings_setup" => true }) }

      notice = "Created #{result.offerings_created.size} offering(s)"
      notice += ", #{result.subjects_created.size} new subject(s)" if result.subjects_created.any?
      notice += ", linked #{result.classes_linked} class group(s)" if result.classes_linked.positive?
      notice += "; skipped #{result.offerings_skipped} existing" if result.offerings_skipped.positive?
      notice += "."
      redirect_to workspace_subjects_path, notice: notice
    rescue Academics::SubjectOfferingsSetup::Error, ActiveRecord::RecordNotFound, ActionController::ParameterMissing => error
      redirect_to workspace_subjects_path, alert: error.message
    end

    def edit
      return unless authorize_workspace!("academics.structure.manage")

      set_page!(title: "Edit #{@subject.name}", breadcrumbs: [
        { label: "Home", path: workspace_path },
        { label: @subject.name, path: workspace_subject_path(@subject) },
        { label: "Edit" }
      ])
    end

    def update
      return unless authorize_workspace!("academics.structure.manage")

      if @subject.update(subject_params)
        audit!("subjects.update", @subject)
        redirect_to workspace_subject_path(@subject), notice: "Subject updated."
      else
        flash.now[:alert] = @subject.errors.full_messages.to_sentence
        render :edit, status: :unprocessable_entity
      end
    end

    def offer
      return unless authorize_workspace!("academics.structure.manage")

      year = scoped_relation(AcademicYear).find(params.require(:academic_year_id))
      result = Academics::SubjectCatalogueSetup.new(organisation: current_organisation, school: current_school)
        .create_offerings!(
          subject_ids: [ @subject.id ],
          academic_year: year,
          education_level_ids: Array(params[:education_level_ids]),
          class_section_ids: Array(params[:class_section_ids])
        )
      result[:created].each { |offering| audit!("subject_offerings.create", offering) }
      redirect_to workspace_subject_path(@subject),
                  notice: "Added #{result[:created].size} offering(s); skipped #{result[:skipped_duplicates]} duplicate(s)."
    rescue Academics::SubjectCatalogueSetup::Error, ActiveRecord::RecordNotFound => error
      redirect_to workspace_subject_path(@subject), alert: error.message
    end

    def assign
      return unless authorize_workspace!("academics.structure.manage")

      year = scoped_relation(AcademicYear).find(params.require(:academic_year_id))
      staff = scoped_relation(StaffMember).find(params.require(:staff_member_id))
      assignment = Academics::TeachingAssigner.new(organisation: current_organisation, school: current_school).assign!(
        staff_member: staff,
        academic_year: year,
        class_section: params[:class_section_id].present? ? scoped_relation(ClassSection).find(params[:class_section_id]) : nil,
        subject: @subject,
        assignment_role: params[:assignment_role].presence || "subject_teacher"
      )
      audit!("teaching_assignments.create", assignment)
      redirect_to workspace_subject_path(@subject), notice: "Teacher assignment saved."
    rescue Academics::TeachingAssigner::Error, ActiveRecord::RecordNotFound => error
      redirect_to workspace_subject_path(@subject), alert: error.message
    end

    private

    def set_subject
      @subject = scoped_relation(Subject).find(params[:id])
    rescue ActiveRecord::RecordNotFound
      redirect_to workspace_subjects_path, alert: "Subject not found."
    end

    def load_directory!
      @directory = Academics::SubjectDirectory.new(
        school: current_school,
        organisation: current_organisation,
        params: params
      )
    end

    def load_offerings_wizard!
      @offerings_setup = Academics::SubjectOfferingsSetup.new(
        organisation: current_organisation,
        school: current_school
      )
      @templates = @offerings_setup.templates
      @pack_label = @offerings_setup.pack_label
      @years = scoped_relation(AcademicYear).order(starts_on: :desc)
      @levels = scoped_relation(EducationLevel).active.ordered
      @existing_subject_names = scoped_relation(Subject).pluck(:name).map(&:downcase)
      @active_year = @years.find { |year| year.status == "active" } || @years.first
      @default_level_ids = @levels.map(&:id)
      @default_subject_names = @templates.map(&:name)
    end

    def subject_params
      params.require(:subject).permit(:name, :code, :status)
    end
  end
end
