# frozen_string_literal: true

module Workspace
  class StaffMembersController < BaseController
    include Workspace::SchoolScoped
    include Workspace::ModalRespondable

    before_action -> { require_current_school! }
    before_action :set_staff, only: %i[show edit update invite assign]

    def index
      return unless authorize_workspace!("people.staff.manage")
      set_page!(title: "Teachers & staff", breadcrumbs: [
        { label: "Home", path: workspace_path }, { label: "Teachers & staff" }
      ])
      load_directory!
      @staff = StaffMember.new(
        organisation: current_organisation,
        school: current_school,
        staff_category: "teacher",
        employment_status: "active"
      )
      @campuses = current_school.campuses.active.order(:display_name)
    end

    def export
      return unless authorize_workspace!("exports.run")

      load_directory!
      csv = People::StaffCsvExporter.new(directory: @directory).call
      filename = "staff-#{current_school.id}-#{Time.zone.today.iso8601}.csv"
      send_data csv, filename: filename, type: "text/csv", disposition: "attachment"
    end

    def import
      return unless authorize_workspace!("imports.run")

      file = params[:csv_file]
      if file.blank?
        return render_import_preview!(error: "Choose a CSV file to preview.", status: :unprocessable_entity) if modal_flow?
        redirect_to workspace_staff_members_path, alert: "Choose a CSV file to import." and return
      end

      if ActiveModel::Type::Boolean.new.cast(params[:confirm])
        result = People::StaffCsvImporter.new(
          organisation: current_organisation,
          school: current_school,
          io: file
        ).call
        audit!("staff_members.import", current_school, metadata: { created: result.created, skipped: result.skipped })
        notice = "Imported #{result.created} staff member#{"s" unless result.created == 1}."
        notice += " Skipped #{result.skipped}." if result.skipped.positive?
        notice += " #{result.errors.first}" if result.errors.any?
        redirect_to workspace_staff_members_path, notice: notice
      else
        preview = People::StaffCsvImporter.new(
          organisation: current_organisation,
          school: current_school,
          io: file
        ).preview
        return render_import_preview!(preview: preview) if modal_flow?
        session[:staff_import_preview] = preview.as_json
        ignored = preview.ignored_columns.any? ? " Ignored columns: #{preview.ignored_columns.join(', ')} (assignments stay separate)." : ""
        redirect_to workspace_staff_members_path(import_preview: 1),
                    notice: "Preview ready: #{preview.valid_rows} valid, #{preview.invalid_rows} invalid, #{preview.duplicates} possible duplicates.#{ignored} Confirm to import."
      end
    rescue People::StaffCsvImporter::Error, CSV::MalformedCSVError => error
      return render_import_preview!(error: error.message, status: :unprocessable_entity) if modal_flow?
      redirect_to workspace_staff_members_path, alert: error.message
    end


    def show
      return unless authorize_workspace!("people.staff.manage")
      set_page!(title: @staff.display_name, breadcrumbs: [
        { label: "Home", path: workspace_path },
        { label: "Teachers & staff", path: workspace_staff_members_path },
        { label: @staff.display_name }
      ])
      @assignments = @staff.teaching_assignments.includes(:academic_year, :class_section, :subject).order(created_at: :desc)
      @years = scoped_relation(AcademicYear).order(starts_on: :desc)
      @classes = scoped_relation(ClassSection).active.order(:name)
      @subjects = scoped_relation(Subject).active.order(:name)
      @invite_roles = %w[teacher school_administrator general_staff bursar admissions_officer librarian]
    end

    def new
      return unless authorize_workspace!("people.staff.manage")
      set_page!(title: "Add staff member", breadcrumbs: [
        { label: "Home", path: workspace_path },
        { label: "Teachers & staff", path: workspace_staff_members_path },
        { label: "Add" }
      ])
      @staff = StaffMember.new(organisation: current_organisation, school: current_school, staff_category: "teacher", employment_status: "active")
      @campuses = current_school.campuses.active.order(:display_name)
    end

    def create
      return unless authorize_workspace!("people.staff.manage")
      @staff = StaffMember.new(staff_params.merge(organisation: current_organisation, school: current_school))
      if @staff.save
        audit!("staff_members.create", @staff)
        redirect_to workspace_staff_member_path(@staff), notice: "Staff member created."
      else
        @campuses = current_school.campuses.active.order(:display_name)
        if modal_flow?
          load_directory!
          @staff_modal_open = true
          set_page!(title: "Teachers & staff", breadcrumbs: [ { label: "Home", path: workspace_path }, { label: "Teachers & staff" } ])
          render :index, status: :unprocessable_entity
        else
          flash.now[:alert] = @staff.errors.full_messages.to_sentence
          render :new, status: :unprocessable_entity
        end
      end
    end

    def edit
      return unless authorize_workspace!("people.staff.manage")
      set_page!(title: "Edit #{@staff.display_name}", breadcrumbs: [
        { label: "Home", path: workspace_path },
        { label: @staff.display_name, path: workspace_staff_member_path(@staff) },
        { label: "Edit" }
      ])
      @campuses = current_school.campuses.active.order(:display_name)
    end

    def update
      return unless authorize_workspace!("people.staff.manage")
      if @staff.update(staff_params)
        audit!("staff_members.update", @staff)
        redirect_to workspace_staff_member_path(@staff), notice: "Staff member updated."
      else
        @campuses = current_school.campuses.active.order(:display_name)
        flash.now[:alert] = @staff.errors.full_messages.to_sentence
        render :edit, status: :unprocessable_entity
      end
    end

    def invite
      return unless authorize_workspace!("invitations.sms.manage")
      phone = params.require(:phone)
      role = params.require(:role_key)
      raise Authorization::Denied, "Role not invitable" unless %w[teacher school_administrator general_staff bursar admissions_officer librarian].include?(role)

      # School-scope invites must omit campus (Invitation#scope_shape_consistency).
      # Campus-assigned staff invite at campus scope when a campus is present.
      invite_scope = @staff.campus_id.present? ? "campus" : "school"
      issued = Invitations::Issuer.new(actor: current_user, membership: current_membership).issue!(
        destination: phone,
        role_key: role,
        organisation: current_organisation,
        school: current_school,
        campus: invite_scope == "campus" ? @staff.campus : nil,
        scope_type: invite_scope,
        target_staff_member: @staff
      )
      audit!("staff_members.invite", @staff, metadata: {
        "invitation_id" => issued.invitation.id,
        "target_staff_member_id" => @staff.id
      })

      redirect_to workspace_invitations_path, notice: "Invitation created for #{@staff.display_name}."
    rescue StandardError => error
      redirect_to workspace_staff_member_path(@staff), alert: error.message
    end

    def assign
      return unless authorize_workspace!("people.staff.manage")

      year = scoped_relation(AcademicYear).find(params.require(:academic_year_id))
      assignment = Academics::TeachingAssigner.new(organisation: current_organisation, school: current_school).assign!(
        staff_member: @staff,
        academic_year: year,
        class_section: params[:class_section_id].present? ? scoped_relation(ClassSection).find(params[:class_section_id]) : nil,
        subject: params[:subject_id].present? ? scoped_relation(Subject).find(params[:subject_id]) : nil,
        assignment_role: params[:assignment_role].presence || "subject_teacher"
      )
      audit!("teaching_assignments.create", assignment)
      redirect_to workspace_staff_member_path(@staff), notice: "Assignment saved."
    rescue Academics::TeachingAssigner::Error, ActiveRecord::RecordNotFound => error
      redirect_to workspace_staff_member_path(@staff), alert: error.message
    end

    private

    def render_import_preview!(preview: nil, error: nil, status: :ok)
      render html: helpers.turbo_frame_tag("staff_import_preview", data: { csv_import_target: "preview" }) {
        helpers.render("workspace/shared/csv_import_preview", preview: preview, error: error,
          resource_label: "staff member", heading_id: "staff-import-heading",
          rows: preview&.sample&.map { |row| { name: row[:name], identifier: row[:employee_code].presence || "No employee code" } },
          note: "Teaching subjects and homerooms are managed separately on staff profiles; importing does not change assignments or grant login access.")
      }, layout: false, status: status
    end

    def set_staff
      @staff = scoped_relation(StaffMember).find(params[:id])
    rescue ActiveRecord::RecordNotFound
      redirect_to workspace_staff_members_path, alert: "Staff member not found."
    end

    def load_directory!
      @directory = People::StaffDirectory.new(
        school: current_school,
        organisation: current_organisation,
        params: params
      )
      @can_import = workspace_gate.allow?("imports.run")
      @can_export = workspace_gate.allow?("exports.run")
    end

    def staff_params
      params.require(:staff_member).permit(:display_name, :given_name, :family_name, :employee_code, :staff_category, :employment_status, :campus_id, :contact_email, :contact_phone_e164, :notes)
    end
  end
end
