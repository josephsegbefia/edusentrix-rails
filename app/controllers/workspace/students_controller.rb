# frozen_string_literal: true

module Workspace
  class StudentsController < BaseController
    include Workspace::SchoolScoped
    include Workspace::ModalRespondable
    include Workspace::CsvImportable

    before_action -> { require_current_school! }
    before_action :set_student, only: %i[
      show edit update enrol change_class transfer_campus withdraw_enrolment complete_enrolment
      link_guardian guardian_relationship archive_guardian_relationship
    ]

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

      if ActiveModel::Type::Boolean.new.cast(params[:confirm])
        review_id = params[:import_review_id].presence || session[import_review_session_key("students")]
        if review_id.blank?
          return render_import_preview!(error: "Preview the file again before importing.", status: :unprocessable_entity) if modal_flow?
          redirect_to workspace_students_path, alert: "Preview the file again before importing." and return
        end

        task = csv_import_coordinator.confirm!(
          import_review_id: review_id,
          uploaded_file: params[:csv_file].presence
        )
        review = ImportReview.find(review_id)
        audit!("students.import", current_school, metadata: { import_review_id: review.id, background_task_id: task.id })
        session.delete(import_review_session_key("students"))
        notice = "Import queued for #{review.row_summary.fetch('valid')} student#{'s' unless review.row_summary.fetch('valid') == 1}. Track progress in Task centre."
        redirect_to workspace_students_path, notice: notice
      else
        file = params[:csv_file]
        if file.blank?
          return render_import_preview!(error: "Choose a CSV file to preview.", status: :unprocessable_entity) if modal_flow?
          redirect_to workspace_students_path, alert: "Choose a CSV file to import." and return
        end

        preview = csv_import_coordinator.stage!(import_type: "students", file: file)
        remember_import_review!("students", preview.import_review_id)
        return render_import_preview!(preview: preview) if modal_flow?

        redirect_to workspace_students_path(import_preview: 1),
                    notice: import_preview_notice(preview, resource: "student")
      end
    rescue Imports::ReviewCoordinator::Error, People::StudentCsvImporter::Error, CSV::MalformedCSVError => error
      return render_import_preview!(error: error.message, status: :unprocessable_entity) if modal_flow?
      redirect_to workspace_students_path, alert: error.message
    end

    def guardian_search
      return unless authorize_workspace!("people.guardians.manage")

      q = params[:q].to_s.strip
      page = [ params[:page].to_i, 1 ].max
      per = 20
      scope = scoped_relation(Guardian).active.order(:display_name, :id)
      if q.present?
        term = "%#{q.downcase}%"
        scope = scope.where(
          "LOWER(display_name) LIKE :q OR LOWER(COALESCE(contact_phone_e164, '')) LIKE :q OR LOWER(COALESCE(contact_email, '')) LIKE :q",
          q: term
        )
      end
      total = scope.count
      options = scope.offset((page - 1) * per).limit(per).map { |guardian| guardian_select_option(guardian) }
      render json: { options: options, q: q, page: page, per: per, total: total }
    end


    def show
      return unless authorize_workspace!("people.students.manage")
      set_page!(title: @student.display_name, breadcrumbs: [
        { label: "Home", path: workspace_path },
        { label: "Students", path: workspace_students_path },
        { label: @student.display_name }
      ])
      @enrolments = @student.enrolments.includes(:academic_year, :campus, class_placements: :class_section).order(enrolled_on: :desc)
      @relationships = @student.guardian_relationships.includes(:guardian).active
      load_student_profile_collections!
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
      @campuses = scoped_relation(Campus).active.order(:display_name)
    end

    def update
      return unless authorize_workspace!("people.students.manage")
      if primary_campus_change_blocked?
        @campuses = scoped_relation(Campus).active.order(:display_name)
        flash.now[:alert] = @student.errors.full_messages.to_sentence
        return render :edit, status: :unprocessable_entity
      end
      if @student.update(student_params)
        audit!("students.update", @student)
        redirect_to workspace_student_path(@student), notice: "Student updated."
      else
        @campuses = scoped_relation(Campus).active.order(:display_name)
        flash.now[:alert] = @student.errors.full_messages.to_sentence
        render :edit, status: :unprocessable_entity
      end
    end

    def enrol
      return unless authorize_workspace!("people.students.manage")
      campus = scoped_relation(Campus).find(params.require(:campus_id))
      year = scoped_relation(AcademicYear).find(params.require(:academic_year_id))
      authorize_scoped_record!(campus)
      authorize_scoped_record!(year)
      enrolment = enrolment_manager.enrol!(
        student: @student,
        campus: campus,
        academic_year: year,
        enrolled_on: parse_optional_date(params[:enrolled_on]) || Date.current
      )
      if params[:class_section_id].present?
        section = scoped_relation(ClassSection).find(params[:class_section_id])
        authorize_scoped_record!(section)
        enrolment_manager.assign_class!(
          enrolment: enrolment,
          class_section: section,
          placed_on: parse_optional_date(params[:placed_on]) || enrolment.enrolled_on
        )
      end
      audit!("students.enrol", @student, metadata: { "enrolment_id" => enrolment.id })
      redirect_to workspace_student_path(@student), notice: "Student enrolled."
    rescue People::StudentEnrolmentManager::Error, ActiveRecord::RecordNotFound => error
      redirect_to workspace_student_path(@student), alert: error.message
    end

    def change_class
      return unless authorize_workspace!("people.students.manage")
      enrolment = scoped_relation(Enrolment).find(params.require(:enrolment_id))
      authorize_scoped_record!(enrolment)
      section = scoped_relation(ClassSection).find(params.require(:class_section_id))
      authorize_scoped_record!(section)
      enrolment_manager.change_class!(
        enrolment: enrolment,
        class_section: section,
        placed_on: parse_optional_date(params[:placed_on]) || Date.current
      )
      audit!("students.change_class", @student, metadata: { "enrolment_id" => enrolment.id, "class_section_id" => section.id })
      redirect_to workspace_student_path(@student), notice: "Class placement updated."
    rescue People::StudentEnrolmentManager::Error, ActiveRecord::RecordNotFound => error
      redirect_to workspace_student_path(@student), alert: error.message
    end

    def transfer_campus
      return unless authorize_workspace!("people.students.manage")
      enrolment = scoped_relation(Enrolment).find(params.require(:enrolment_id))
      authorize_scoped_record!(enrolment)
      campus = scoped_relation(Campus).find(params.require(:campus_id))
      authorize_scoped_record!(campus)
      section = params[:class_section_id].present? ? scoped_relation(ClassSection).find(params[:class_section_id]) : nil
      authorize_scoped_record!(section) if section
      enrolment_manager.transfer_campus!(
        student: @student,
        enrolment: enrolment,
        new_campus: campus,
        transferred_on: parse_optional_date(params[:transferred_on]) || Date.current,
        class_section: section
      )
      audit!("students.transfer_campus", @student, metadata: { "enrolment_id" => enrolment.id, "campus_id" => campus.id })
      redirect_to workspace_student_path(@student), notice: "Campus transfer recorded."
    rescue People::StudentEnrolmentManager::Error, ActiveRecord::RecordNotFound => error
      redirect_to workspace_student_path(@student), alert: error.message
    end

    def withdraw_enrolment
      return unless authorize_workspace!("people.students.manage")
      enrolment = scoped_relation(Enrolment).find(params.require(:enrolment_id))
      authorize_scoped_record!(enrolment)
      enrolment_manager.withdraw!(
        enrolment: enrolment,
        withdrawn_on: parse_optional_date(params[:withdrawn_on]) || Date.current
      )
      audit!("students.withdraw", @student, metadata: { "enrolment_id" => enrolment.id })
      redirect_to workspace_student_path(@student), notice: "Enrolment marked withdrawn."
    rescue People::StudentEnrolmentManager::Error, ActiveRecord::RecordNotFound => error
      redirect_to workspace_student_path(@student), alert: error.message
    end

    def complete_enrolment
      return unless authorize_workspace!("people.students.manage")
      enrolment = scoped_relation(Enrolment).find(params.require(:enrolment_id))
      authorize_scoped_record!(enrolment)
      enrolment_manager.complete_enrolment!(
        enrolment: enrolment,
        completed_on: parse_optional_date(params[:completed_on]) || Date.current
      )
      audit!("students.complete_enrolment", @student, metadata: { "enrolment_id" => enrolment.id })
      redirect_to workspace_student_path(@student), notice: "Enrolment marked completed."
    rescue People::StudentEnrolmentManager::Error, ActiveRecord::RecordNotFound => error
      redirect_to workspace_student_path(@student), alert: error.message
    end

    def link_guardian
      return unless authorize_workspace!("people.students.manage")
      guardian = scoped_relation(Guardian).find(params.require(:guardian_id))
      authorize_scoped_record!(guardian)
      relationship = guardian_relationship_manager.link_existing!(
        student: @student,
        guardian: guardian,
        **guardian_relationship_attrs
      )
      audit!("students.link_guardian", @student, metadata: { "guardian_id" => guardian.id, "relationship_id" => relationship.id })
      redirect_to workspace_student_path(@student), notice: "Guardian linked."
    rescue People::GuardianRelationshipManager::Error, ActiveRecord::RecordNotFound => error
      redirect_to workspace_student_path(@student), alert: error.message
    end

    def guardian_relationship
      return unless authorize_workspace!("people.students.manage")
      relationship = @student.guardian_relationships.find(params.require(:relationship_id))
      authorize_scoped_record!(relationship)
      guardian_relationship_manager.update_relationship!(relationship: relationship, attrs: guardian_relationship_attrs)
      audit!("students.guardian_relationship.update", relationship)
      redirect_to workspace_student_path(@student), notice: "Guardian relationship updated."
    rescue People::GuardianRelationshipManager::Error, ActiveRecord::RecordNotFound => error
      redirect_to workspace_student_path(@student), alert: error.message
    end

    def archive_guardian_relationship
      return unless authorize_workspace!("people.students.manage")
      relationship = @student.guardian_relationships.find(params.require(:relationship_id))
      authorize_scoped_record!(relationship)
      guardian_relationship_manager.remove_relationship!(relationship: relationship)
      audit!("students.guardian_relationship.archive", relationship)
      redirect_to workspace_student_path(@student), notice: "Guardian link archived."
    rescue People::GuardianRelationshipManager::Error, ActiveRecord::RecordNotFound => error
      redirect_to workspace_student_path(@student), alert: error.message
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

    def import_preview_notice(preview, resource:)
      message = "Preview ready: #{preview.valid_rows} valid, #{preview.invalid_rows} rejected, #{preview.duplicates} existing IDs."
      if preview.invalid_rows.positive?
        "#{message} Resolve rejected rows before importing."
      else
        "#{message} Confirm to import."
      end
    end

    def render_import_preview!(preview: nil, error: nil, status: :ok)
      render html: helpers.turbo_frame_tag("student_import_preview", data: { student_import_target: "preview" }) {
        helpers.render("workspace/students/import_preview", preview: preview, error: error)
      }, layout: false, status: status
    end

    def set_student
      @student = scoped_relation(Student).find(params[:id])
      authorize_scoped_record!(@student)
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
          guardian_search_path: @guardian_search_path,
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
      @guardian_search_path = guardian_search_workspace_students_path
      merge_selected_guardians_into_picker!
    end

    def load_student_profile_collections!
      @campuses = scoped_relation(Campus).active.order(:display_name)
      @years = scoped_relation(AcademicYear).order(starts_on: :desc)
      @classes = scoped_relation(ClassSection).active.includes(:education_level).order(:name)
      @guardian_search_path = guardian_search_workspace_students_path
      @existing_guardians = scoped_relation(Guardian).active.order(:display_name, :id).limit(20)
    end

    def merge_selected_guardians_into_picker!
      base = scoped_relation(Guardian).active.order(:display_name, :id).limit(20).to_a
      selected_ids = Array(@draft&.payload&.dig("guardians")).filter_map { |entry| entry["guardian_id"].presence }
      if selected_ids.any?
        extras = scoped_relation(Guardian).active.where(id: selected_ids).where.not(id: base.map(&:id))
        base.concat(extras.to_a)
      end
      @existing_guardians = base
    end

    def enrolment_manager
      People::StudentEnrolmentManager.new(organisation: current_organisation, school: current_school, actor: current_user)
    end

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

    def guardian_select_option(guardian)
      description = [ guardian.contact_phone_e164, guardian.contact_email ].compact_blank.join(" · ")
      { value: guardian.id, label: guardian.display_name, description: description.presence }.compact
    end

    def primary_campus_change_blocked?
      return false unless student_params.key?(:primary_campus_id)

      new_campus_id = student_params[:primary_campus_id].presence
      return false if new_campus_id.to_s == @student.primary_campus_id.to_s

      active = @student.enrolments.active.order(enrolled_on: :desc).first
      return false unless active

      if new_campus_id.present? && new_campus_id.to_s != active.campus_id.to_s
        @student.errors.add(
          :primary_campus_id,
          "must match the active enrolment campus (#{active.campus.display_name}). Use Transfer campus on the student profile."
        )
        return true
      end
      false
    end

    def parse_optional_date(value)
      return nil if value.blank?

      Date.parse(value.to_s)
    rescue ArgumentError
      nil
    end
  end
end
