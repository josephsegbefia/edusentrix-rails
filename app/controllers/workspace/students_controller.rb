# frozen_string_literal: true

module Workspace
  class StudentsController < BaseController
    include Workspace::SchoolScoped
    include Workspace::ModalRespondable

    before_action -> { require_current_school! }
    before_action :set_student, only: %i[show edit update]

    def index
      return unless authorize_workspace!("people.students.manage")
      set_page!(title: "Students", breadcrumbs: [
        { label: "Home", path: workspace_path }, { label: "Students" }
      ])
      load_directory!
    end

    def export
      return unless authorize_workspace!("exports.run")

      load_directory!
      csv = People::StudentCsvExporter.new(directory: @directory).call
      filename = "students-#{current_school.id}-#{Time.zone.today.iso8601}.csv"
      send_data csv, filename: filename, type: "text/csv", disposition: "attachment"
    end

    def import
      return unless authorize_workspace!("imports.run")

      file = params[:csv_file]
      if file.blank?
        return render_import_preview!(error: "Choose a CSV file to preview.", status: :unprocessable_entity) if modal_flow?
        redirect_to workspace_students_path, alert: "Choose a CSV file to import." and return
      end

      if ActiveModel::Type::Boolean.new.cast(params[:confirm])
        result = People::StudentCsvImporter.new(
          organisation: current_organisation,
          school: current_school,
          actor: current_user,
          io: file
        ).call

        audit!("students.import", current_school, metadata: { created: result.created, skipped: result.skipped })
        notice = "Imported #{result.created} student#{"s" unless result.created == 1}."
        notice += " Skipped #{result.skipped}." if result.skipped.positive?
        notice += " #{result.errors.first}" if result.errors.any?
        redirect_to workspace_students_path, notice: notice
      else
        preview = People::StudentCsvImporter.new(
          organisation: current_organisation,
          school: current_school,
          actor: current_user,
          io: file
        ).preview
        return render_import_preview!(preview: preview) if modal_flow?

        session[:student_import_preview] = preview.as_json
        redirect_to workspace_students_path(import_preview: 1),
                    notice: "Preview ready: #{preview.valid_rows} valid, #{preview.invalid_rows} invalid, #{preview.duplicates} possible duplicates. Confirm to import."
      end
    rescue People::StudentCsvImporter::Error, CSV::MalformedCSVError => error
      return render_import_preview!(error: error.message, status: :unprocessable_entity) if modal_flow?
      redirect_to workspace_students_path, alert: error.message
    end

    def guardian_search
      return unless authorize_workspace!("people.guardians.manage")

      q = params[:q].to_s.strip
      page = [ params[:page].to_i, 1 ].max
      per = 20
      scope = scoped_relation(Guardian).active.order(:display_name)
      if q.present?
        term = "%#{q.downcase}%"
        scope = scope.where(
          "LOWER(display_name) LIKE :q OR LOWER(COALESCE(contact_phone_e164, '')) LIKE :q OR LOWER(COALESCE(contact_email, '')) LIKE :q",
          q: term
        )
      end
      total = scope.count
      rows = scope.offset((page - 1) * per).limit(per).map do |guardian|
        {
          id: guardian.id,
          display_name: guardian.display_name,
          contact_phone_e164: guardian.contact_phone_e164,
          contact_email: guardian.contact_email
        }
      end
      render json: { q: q, page: page, per: per, total: total, results: rows }
    end


    def show
      return unless authorize_workspace!("people.students.manage")
      set_page!(title: @student.display_name, breadcrumbs: [
        { label: "Home", path: workspace_path },
        { label: "Students", path: workspace_students_path },
        { label: @student.display_name }
      ])
      @enrolments = @student.enrolments.includes(:academic_year, :campus, :class_placements).order(enrolled_on: :desc)
      @relationships = @student.guardian_relationships.includes(:guardian).active
    end

    def new
      redirect_to register_workspace_students_path
    end

    def create
      redirect_to register_workspace_students_path
    end

    def edit
      return unless authorize_workspace!("people.students.manage")
      set_page!(title: "Edit #{@student.display_name}", breadcrumbs: [
        { label: "Home", path: workspace_path },
        { label: @student.display_name, path: workspace_student_path(@student) },
        { label: "Edit" }
      ])
      @campuses = current_school.campuses.active.order(:display_name)
    end

    def update
      return unless authorize_workspace!("people.students.manage")
      if @student.update(student_params)
        audit!("students.update", @student)
        redirect_to workspace_student_path(@student), notice: "Student updated."
      else
        @campuses = current_school.campuses.active.order(:display_name)
        flash.now[:alert] = @student.errors.full_messages.to_sentence
        render :edit, status: :unprocessable_entity
      end
    end

    def register
      return unless authorize_workspace!("people.students.manage")

      prepare_registration_wizard!

      if request.patch?
        step = params.require(:step)
        registrar = student_registrar
        registrar.save_step!(@draft, step: step, attrs: step_attrs(step))
        next_step = next_step_after(step)
        @draft.update!(current_step: next_step)
        @step = next_step
        load_registration_collections
        return render_registration_wizard!(status: :ok) if modal_flow?

        redirect_to register_workspace_students_path(step: next_step) and return
      end

      @step = params[:step].presence || @draft.current_step
      load_registration_collections
      return render_registration_wizard! if modal_flow?

      set_page!(title: "Register student", breadcrumbs: [
        { label: "Home", path: workspace_path },
        { label: "Students", path: workspace_students_path },
        { label: "Register" }
      ])
    rescue People::StudentRegistrar::Error => error
      @registration_error = error.message
      flash.now[:alert] = error.message
      @step = params[:step].presence || @draft&.current_step || "personal"
      load_registration_collections
      return render_registration_wizard!(status: :unprocessable_entity) if modal_flow?

      render :register, status: :unprocessable_entity
    end

    def register_complete
      return unless authorize_workspace!("people.students.manage")
      draft = student_registrar.load_draft!(idempotency_key: session[:student_reg_key])
      student = student_registrar.complete!(draft)
      session.delete(:student_reg_key)
      notice = student.placed? ? "Student registered." : "Student record created without academic placement."
      redirect_to workspace_student_path(student), notice: notice
    rescue People::StudentRegistrar::Error, ActiveRecord::RecordInvalid, ActiveRecord::RecordNotFound => error
      if modal_flow? && draft&.status == "draft"
        @registration_error = error.message
        @step = "review"
        @draft = draft
        load_directory!
        load_registration_collections
        set_page!(title: "Students", breadcrumbs: [ { label: "Home", path: workspace_path }, { label: "Students" } ])
        return render :index, status: :unprocessable_entity
      end
      return redirect_to workspace_students_path, alert: error.message if modal_flow?
      redirect_to register_workspace_students_path(step: "review", modal: (params[:modal] if modal_flow?)), alert: error.message
    end


    private

    def render_import_preview!(preview: nil, error: nil, status: :ok)
      render html: helpers.turbo_frame_tag("student_import_preview", data: { student_import_target: "preview" }) {
        helpers.render("workspace/students/import_preview", preview: preview, error: error)
      }, layout: false, status: status
    end

    def set_student
      @student = scoped_relation(Student).find(params[:id])
    rescue ActiveRecord::RecordNotFound
      redirect_to workspace_students_path, alert: "Student not found."
    end

    def load_directory!
      @directory = People::StudentDirectory.new(
        school: current_school,
        organisation: current_organisation,
        params: params,
        relation: scoped_relation(Student)
      )
      @campuses = resource_scope.relation(Campus).active.order(:display_name)
      @classes = scoped_relation(ClassSection).active.includes(:education_level).order(:name)
      @education_levels = scoped_relation(EducationLevel).active.order(:position, :name)
      @genders = scoped_relation(Student).where.not(gender: [ nil, "" ]).distinct.order(:gender).pluck(:gender)
      @can_import = workspace_gate.allow?("imports.run")
      @can_export = workspace_gate.allow?("exports.run")
    end


    def student_params
      params.require(:student).permit(:given_name, :family_name, :other_names, :student_identifier, :date_of_birth, :gender, :status, :primary_campus_id, :notes)
    end

    def student_registrar
      People::StudentRegistrar.new(
        actor: current_user,
        membership: current_membership,
        organisation: current_organisation,
        school: current_school
      )
    end

    def prepare_registration_wizard!
      @draft = student_registrar.find_or_start_draft!(
        idempotency_key: params[:idempotency_key].presence || session[:student_reg_key] || SecureRandom.uuid
      )
      session[:student_reg_key] = @draft.idempotency_key
      @step = params[:step].presence || @draft.current_step
      load_registration_collections
    end

    def render_registration_wizard!(status: :ok)
      render html: helpers.turbo_frame_tag("student_register_wizard") {
        helpers.render(
          "workspace/students/register_wizard",
          step: @step,
          draft: @draft,
          campuses: @campuses,
          years: @years,
          classes: @classes,
          existing_guardians: @existing_guardians,
          modal: true
        )
      }, layout: false, status: status
    end

    def step_attrs(step)
      case step.to_s
      when "personal"
        params.require(:personal).permit(:given_name, :family_name, :other_names, :student_identifier, :date_of_birth, :gender).to_h
      when "placement"
        params.require(:placement).permit(:campus_id, :academic_year_id, :class_section_id, :enrolled_on).to_h
      when "guardians"
        Array(params.dig(:guardians, :entries)).filter_map do |entry|
          next if entry.blank?

          permitted = entry.permit(
            :guardian_id, :display_name, :given_name, :family_name,
            :contact_phone_e164, :contact_email, :relationship_type,
            :legal_guardian, :emergency_contact, :financial_responsibility
          ).to_h
          next if permitted["guardian_id"].blank? && permitted["display_name"].blank?

          permitted
        end
      when "additional"
        params.fetch(:additional, {}).permit(:notes).to_h
      else
        {}
      end
    end

    def next_step_after(step)
      steps = StudentRegistrationDraft::STEPS
      index = steps.index(step.to_s) || 0
      steps[[ index + 1, steps.size - 1 ].min]
    end

    def load_registration_collections
      @campuses = resource_scope.relation(Campus).active.order(:display_name)
      @years = scoped_relation(AcademicYear).order(starts_on: :desc)
      @classes = scoped_relation(ClassSection).active.order(:name)
      # Initial page of searchable guardians — full search via guardian_search JSON.
      @existing_guardians = scoped_relation(Guardian).active.order(:display_name).limit(20)
      @guardian_search_path = guardian_search_workspace_students_path
    end
  end
end
