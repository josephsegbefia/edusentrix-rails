# frozen_string_literal: true

module Workspace
  class ClassSectionsController < BaseController
    include Workspace::SchoolScoped
    include Workspace::ModalRespondable
    include Workspace::BoundSessionDraftContext

    before_action -> { require_current_school! }
    before_action :set_section, only: %i[show edit update assign_wizard assign_wizard_confirm]

    def index
      return unless authorize_workspace!("academics.structure.manage")

      set_page!(title: "Classes", breadcrumbs: [
        { label: "Home", path: workspace_path }, { label: "Classes" }
      ])
      load_directory!
      load_form_collections
      @bulk_step = "basics"
      @bulk_draft = bulk_class_draft_from_session
      @section = build_default_section
    end

    def export
      return unless authorize_workspace!("exports.run")

      load_directory!
      csv = Academics::ClassCsvExporter.new(directory: @directory).call
      filename = "classes-#{current_school.id}-#{Time.zone.today.iso8601}.csv"
      send_data csv, filename: filename, type: "text/csv", disposition: "attachment"
    end

    def show
      return unless authorize_workspace!("academics.structure.manage")

      set_page!(title: @section.name, breadcrumbs: [
        { label: "Home", path: workspace_path },
        { label: "Classes", path: workspace_class_sections_path },
        { label: @section.name }
      ])
      @placements = @section.class_placements.includes(enrolment: :student).where(status: "current")
      @offerings = SubjectOffering.where(school_id: current_school.id, class_section_id: @section.id).includes(:subject)
      @assignments = TeachingAssignment.where(school_id: current_school.id, class_section_id: @section.id).includes(:staff_member, :subject)
      @enrolment_count = @placements.size
      load_assignment_wizard_collections!
      @assign_step = "subjects"
      @assign_draft = assign_draft_for_section!(@section)
    end

    def assign_wizard
      return unless authorize_workspace!("academics.structure.manage")

      load_assignment_wizard_collections!
      @assign_step = params[:step].presence || "subjects"
      @assign_draft = assign_draft_for_section!(@section)

      if request.patch?
        case params[:step].to_s
        when "subjects"
          @assign_draft["subject_ids"] = Array(params[:subject_ids]).reject(&:blank?)
          @assign_draft["class_section_id"] = @section.id
          if @assign_draft["subject_ids"].blank?
            flash.now[:alert] = "Select at least one subject."
            @assign_step = "subjects"
          else
            store_assign_draft!(@assign_draft)
            @assign_step = "teachers"
          end
        when "teachers"
          mapping = {}
          Array(params[:teacher_for]).each do |subject_id, staff_id|
            mapping[subject_id] = staff_id if staff_id.present?
          end
          @assign_draft["teacher_for"] = mapping
          @assign_draft["class_section_id"] = @section.id
          if mapping.blank?
            flash.now[:alert] = "Assign at least one teacher."
            @assign_step = "teachers"
          else
            store_assign_draft!(@assign_draft)
            @assign_step = "review"
          end
        end
      end


      if modal_flow?
        render html: helpers.turbo_frame_tag("assign_wizard") {
          helpers.render(
            "workspace/class_sections/assign_wizard",
            section: @section,
            step: @assign_step,
            draft: @assign_draft,
            subjects: @subjects,
            teachers: @teachers,
            modal: true
          )
        }, layout: false
      else
        set_page!(title: "Assign teachers", breadcrumbs: [
          { label: "Home", path: workspace_path },
          { label: @section.name, path: workspace_class_section_path(@section) },
          { label: "Assign" }
        ])
        render :assign_wizard_page
      end
    end

    def assign_wizard_confirm
      return unless authorize_workspace!("academics.structure.manage")

      draft = assign_draft_for_section!(@section, completion: true)
      if draft["class_section_id"].present? && draft["class_section_id"].to_s != @section.id.to_s
        raise Academics::TeachingAssigner::Error, "Assignment draft belongs to another class. Restart the wizard."
      end
      teacher_for = draft["teacher_for"] || {}
      assigner = Academics::TeachingAssigner.new(organisation: current_organisation, school: current_school)
      created = 0
      ActiveRecord::Base.transaction do
        teacher_for.each do |subject_id, staff_id|
          subject = scoped_relation(Subject).find(subject_id)
          staff = scoped_relation(StaffMember).find(staff_id)
          assignment = assigner.assign!(
            staff_member: staff,
            academic_year: @section.academic_year,
            class_section: @section,
            subject: subject,
            assignment_role: "subject_teacher"
          )
          audit!("teaching_assignments.create", assignment, metadata: { "wizard" => true })
          created += 1
        end
      end
      clear_assign_draft!(@section)
      redirect_to workspace_class_section_path(@section), notice: "Saved #{created} teacher assignment(s)."
    rescue Workspace::BoundSessionDraft::Stale => error
      redirect_to workspace_class_section_path(@section), alert: error.message
    rescue Academics::TeachingAssigner::Error, ActiveRecord::RecordNotFound => error
      redirect_to workspace_class_section_path(@section), alert: error.message
    end


    def new
      return unless authorize_workspace!("academics.structure.manage")

      set_page!(title: "Add class", breadcrumbs: [
        { label: "Home", path: workspace_path },
        { label: "Classes", path: workspace_class_sections_path },
        { label: "Add" }
      ])
      load_form_collections
      active_year = @years.find { |year| year.status == "active" } || @years.first
      default_campus = current_campus || @campuses.first
      @section = ClassSection.new(
        organisation: current_organisation,
        school: current_school,
        status: "active",
        academic_year: active_year,
        campus: default_campus
      )
      if params[:education_level_id].present? && active_year && default_campus
        level = @levels.find { |row| row.id == params[:education_level_id] }
        if level
          @section.education_level = level
          @section.name = Academics::BulkClassCreator.new(organisation: current_organisation, school: current_school)
            .suggest_name(level_name: level.name, academic_year: active_year, campus: default_campus)
        end
      end
    end

    def create
      return unless authorize_workspace!("academics.structure.manage")

      @section = ClassSection.new(section_params.merge(organisation: current_organisation, school: current_school))
      authorize_scoped_record!(@section)
      if @section.save
        sync_class_teacher_assignment!(@section)
        audit!("class_sections.create", @section)
        redirect_to workspace_class_section_path(@section), notice: "Class created."
      else
        load_form_collections
        if modal_flow?
          load_directory!
          @class_dialog_open = true
          set_page!(title: "Classes", breadcrumbs: [ { label: "Home", path: workspace_path }, { label: "Classes" } ])
          render :index, status: :unprocessable_entity
        else
          flash.now[:alert] = @section.errors.full_messages.to_sentence
          render :new, status: :unprocessable_entity
        end
      end
    end

    def bulk
      return unless authorize_workspace!("academics.structure.manage")

      load_form_collections
      @step = params[:step].presence || "basics"
      @draft = bulk_class_draft_from_session
      load_bulk_proposals! if @step == "review"

      if modal_flow?
        render html: helpers.turbo_frame_tag("bulk_class_wizard") {
          helpers.render(
            "workspace/class_sections/bulk_wizard",
            step: @step,
            draft: @draft,
            years: @years,
            campuses: @campuses,
            levels: @levels,
            proposals: @proposals,
            modal: true
          )
        }, layout: false
      else
        set_page!(title: "Bulk create classes", breadcrumbs: [
          { label: "Home", path: workspace_path },
          { label: "Classes", path: workspace_class_sections_path },
          { label: "Bulk create" }
        ])
      end
    end

    def bulk_create
      return unless authorize_workspace!("academics.structure.manage")

      step = params.require(:step)
      draft_context = bound_session_draft_context(workflow: "bulk_class")
      draft = if step == "review"
        Workspace::BoundSessionDraft.fetch_for_completion!(session, :bulk_class_draft, context: draft_context)
      else
        bulk_class_draft_from_session
      end

      case step
      when "basics"
        draft.merge!(params.permit(:academic_year_id, :campus_id, :naming, :capacity).to_h)
        Workspace::BoundSessionDraft.store!(session, :bulk_class_draft, draft, context: draft_context)
        respond_bulk_step!("levels", draft)
      when "levels"
        configs = Array(params[:levels]).filter_map do |row|
          row = row.permit(:education_level_id, :stream_count, :selected).to_h
          next unless ActiveModel::Type::Boolean.new.cast(row["selected"]) || row["stream_count"].to_i.positive?

          {
            "education_level_id" => row["education_level_id"],
            "stream_count" => [ row["stream_count"].to_i, 1 ].max
          }
        end
        draft["level_configs"] = configs
        Workspace::BoundSessionDraft.store!(session, :bulk_class_draft, draft, context: draft_context)
        respond_bulk_step!("review", draft)
      when "review"
        year = scoped_relation(AcademicYear).find(draft.fetch("academic_year_id"))
        campus = scoped_relation(Campus).find(draft.fetch("campus_id"))
        result = Academics::BulkClassCreator.new(organisation: current_organisation, school: current_school).create!(
          academic_year: year,
          campus: campus,
          level_configs: draft["level_configs"] || [],
          naming: draft["naming"] || "letters",
          default_capacity: draft["capacity"],
          class_teacher_id: draft["class_teacher_id"]
        )
        result[:created].each do |section|
          sync_class_teacher_assignment!(section)
          audit!("class_sections.create", section, metadata: { "bulk" => true })
        end
        Workspace::BoundSessionDraft.clear!(session, :bulk_class_draft)

        redirect_to workspace_class_sections_path,
                    notice: "Created #{result[:created].size} class(es); skipped #{result[:skipped_duplicates]} duplicate name(s)."
      else
        redirect_to bulk_workspace_class_sections_path(modal: (modal_flow? ? 1 : nil))
      end
    rescue Workspace::BoundSessionDraft::Stale => error
      Workspace::BoundSessionDraft.clear!(session, :bulk_class_draft)
      redirect_to bulk_workspace_class_sections_path(step: "basics", modal: (modal_flow? ? 1 : nil)), alert: error.message
    rescue Academics::BulkClassCreator::Error, ActiveRecord::RecordNotFound, KeyError => error
      redirect_to bulk_workspace_class_sections_path(step: "basics", modal: (modal_flow? ? 1 : nil)), alert: error.message
    end

    def edit
      return unless authorize_workspace!("academics.structure.manage")

      set_page!(title: "Edit #{@section.name}", breadcrumbs: [
        { label: "Home", path: workspace_path },
        { label: @section.name, path: workspace_class_section_path(@section) },
        { label: "Edit" }
      ])
      load_form_collections
    end

    def update
      return unless authorize_workspace!("academics.structure.manage")

      if @section.update(section_params)
        sync_class_teacher_assignment!(@section)
        audit!("class_sections.update", @section)
        redirect_to workspace_class_section_path(@section), notice: "Class updated."
      else
        load_form_collections
        flash.now[:alert] = @section.errors.full_messages.to_sentence
        render :edit, status: :unprocessable_entity
      end
    end

    private

    def set_section
      @section = scoped_relation(ClassSection).find(params[:id])
      authorize_scoped_record!(@section)
    rescue ActiveRecord::RecordNotFound
      redirect_to workspace_class_sections_path, alert: "Class not found."
    end

    def load_directory!
      @directory = Academics::ClassDirectory.new(
        school: current_school,
        organisation: current_organisation,
        params: params,
        relation: scoped_relation(ClassSection)
      )
    end

    def section_params
      params.require(:class_section).permit(:campus_id, :academic_year_id, :education_level_id, :name, :section_label, :capacity, :status, :class_teacher_staff_member_id)
    end

    def load_form_collections
      @campuses = scoped_relation(Campus).active.order(:display_name)
      @years = scoped_relation(AcademicYear).order(starts_on: :desc)
      @levels = scoped_relation(EducationLevel).active.ordered
      @teachers = scoped_relation(StaffMember).active.teachers.order(:display_name)
    end

    def build_default_section
      active_year = @years.find { |year| year.status == "active" } || @years.first
      default_campus = current_campus || @campuses.first
      ClassSection.new(
        organisation: current_organisation,
        school: current_school,
        status: "active",
        academic_year: active_year,
        campus: default_campus
      )
    end

    def load_bulk_proposals!
      year = scoped_relation(AcademicYear).find(@draft.fetch("academic_year_id"))
      campus = scoped_relation(Campus).find(@draft.fetch("campus_id"))
      @proposals = Academics::BulkClassCreator.new(organisation: current_organisation, school: current_school).preview(
        academic_year: year,
        campus: campus,
        level_configs: @draft["level_configs"] || [],
        naming: @draft["naming"] || "letters",
        default_capacity: @draft["capacity"]
      )
    rescue KeyError, ActiveRecord::RecordNotFound
      @proposals = []
    end

    def load_assignment_wizard_collections!
      @subjects = scoped_relation(Subject).active.order(:name)
      @teachers = scoped_relation(StaffMember).active.teachers.order(:display_name)
    end

    def bulk_class_draft_from_session
      Workspace::BoundSessionDraft.load!(
        session,
        :bulk_class_draft,
        context: bound_session_draft_context(workflow: "bulk_class")
      )
    end

    def teaching_assign_draft_context
      bound_session_draft_context(workflow: "teaching_assign")
    end

    def assign_draft_for_section!(section, completion: false)
      loader = if completion
        Workspace::BoundSessionDraft.method(:fetch_bucket_for_completion!)
      else
        Workspace::BoundSessionDraft.method(:load_bucket!)
      end

      draft = loader.call(
        session,
        :teaching_assign_drafts,
        section.id.to_s,
        context: teaching_assign_draft_context
      )
      if draft["class_section_id"].present? && draft["class_section_id"].to_s != section.id.to_s
        clear_assign_draft!(section)
        draft = {}
      end
      draft["class_section_id"] ||= section.id
      draft
    rescue Workspace::BoundSessionDraft::Stale
      clear_assign_draft!(section)
      raise
    end

    def store_assign_draft!(draft)
      section_id = draft["class_section_id"].to_s
      Workspace::BoundSessionDraft.store_bucket!(
        session,
        :teaching_assign_drafts,
        section_id,
        draft,
        context: teaching_assign_draft_context
      )
    end

    def clear_assign_draft!(section)
      Workspace::BoundSessionDraft.clear_bucket!(session, :teaching_assign_drafts, section.id.to_s)
    end


    def respond_bulk_step!(step, draft)
      load_form_collections
      @step = step
      @draft = draft
      load_bulk_proposals! if step == "review"

      if modal_flow?
        render html: helpers.turbo_frame_tag("bulk_class_wizard") {
          helpers.render(
            "workspace/class_sections/bulk_wizard",
            step: @step,
            draft: @draft,
            years: @years,
            campuses: @campuses,
            levels: @levels,
            proposals: @proposals,
            modal: true
          )
        }, layout: false
      else
        redirect_to bulk_workspace_class_sections_path(step: step)
      end
    end

    def sync_class_teacher_assignment!(section)
      Academics::TeachingAssigner.new(organisation: current_organisation, school: current_school)
                                .sync_class_teacher!(class_section: section)
    end
  end
end
