# frozen_string_literal: true

module Workspace
  class StaffMembersController < BaseController
    include Workspace::SchoolScoped
    include Workspace::ModalRespondable
    include Workspace::CsvImportable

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
      @campuses = scoped_relation(Campus).active.order(:display_name)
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

      if ActiveModel::Type::Boolean.new.cast(params[:confirm])
        review_id = params[:import_review_id].presence || session[import_review_session_key("staff")]
        if review_id.blank?
          return render_import_preview!(error: "Preview the file again before importing.", status: :unprocessable_entity) if modal_flow?
          redirect_to workspace_staff_members_path, alert: "Preview the file again before importing." and return
        end

        task = csv_import_coordinator.confirm!(
          import_review_id: review_id,
          uploaded_file: params[:csv_file].presence
        )
        review = ImportReview.find(review_id)
        audit!("staff_members.import", current_school, metadata: { import_review_id: review.id, background_task_id: task.id })
        session.delete(import_review_session_key("staff"))
        notice = "Import queued for #{review.row_summary.fetch('valid')} staff member#{'s' unless review.row_summary.fetch('valid') == 1}. Track progress in Task centre."
        redirect_to workspace_staff_members_path, notice: notice
      else
        file = params[:csv_file]
        if file.blank?
          return render_import_preview!(error: "Choose a CSV file to preview.", status: :unprocessable_entity) if modal_flow?
          redirect_to workspace_staff_members_path, alert: "Choose a CSV file to import." and return
        end

        preview = csv_import_coordinator.stage!(import_type: "staff", file: file)
        remember_import_review!("staff", preview.import_review_id)
        return render_import_preview!(preview: preview) if modal_flow?

        redirect_to workspace_staff_members_path(import_preview: 1), notice: staff_import_preview_notice(preview)
      end
    rescue Imports::ReviewCoordinator::Error, People::StaffCsvImporter::Error, CSV::MalformedCSVError => error
      return render_import_preview!(error: error.message, status: :unprocessable_entity) if modal_flow?
      redirect_to workspace_staff_members_path, alert: error.message
    end


    def show
      return unless authorize_workspace!("people.staff.manage")
      load_profile!
    end

    def new
      return unless authorize_workspace!("people.staff.manage")
      set_page!(title: "Add staff member", breadcrumbs: [
        { label: "Home", path: workspace_path },
        { label: "Teachers & staff", path: workspace_staff_members_path },
        { label: "Add" }
      ])
      @staff = StaffMember.new(organisation: current_organisation, school: current_school, staff_category: "teacher", employment_status: "active")
      @campuses = scoped_relation(Campus).active.order(:display_name)
    end

    def create
      return unless authorize_workspace!("people.staff.manage")
      @staff = StaffMember.new(staff_params.merge(organisation: current_organisation, school: current_school))
      authorize_scoped_record!(@staff)
      if @staff.save
        audit!("staff_members.create", @staff)
        redirect_to workspace_staff_member_path(@staff), notice: "Staff member created."
      else
        @campuses = scoped_relation(Campus).active.order(:display_name)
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
      @campuses = scoped_relation(Campus).where("status = 'active' OR id = ?", @staff.campus_id).order(:display_name)
    end

    def update
      return unless authorize_workspace!("people.staff.manage")
      if @staff.update(staff_params)
        audit!("staff_members.update", @staff)
        redirect_to workspace_staff_member_path(@staff), notice: "Staff member updated."
      else
        if modal_flow?
          @staff_form = @staff
          @staff = scoped_relation(StaffMember).find(@staff.id)
          load_profile!
          @edit_staff_open = true
          render :show, status: :unprocessable_entity
        else
          @campuses = scoped_relation(Campus).active.order(:display_name)
          flash.now[:alert] = @staff.errors.full_messages.to_sentence
          render :edit, status: :unprocessable_entity
        end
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
      if modal_flow?
        load_profile!
        @invite_error = error.message
        @invite_open = true
        render :show, status: :unprocessable_entity
      else
        redirect_to workspace_staff_member_path(@staff), alert: error.message
      end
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
    rescue Academics::TeachingAssigner::Error, ActiveRecord::RecordNotFound, ActionController::ParameterMissing => error
      if modal_flow?
        load_profile!
        @assignment_error = error.message
        @assignment_open = true
        render :show, status: :unprocessable_entity
      else
        redirect_to workspace_staff_member_path(@staff), alert: error.message
      end
    end

    private

    def load_profile!
      set_page!(title: @staff.display_name, breadcrumbs: [
        { label: "Home", path: workspace_path }, { label: "Teachers & staff", path: workspace_staff_members_path }, { label: @staff.display_name }
      ])
      @assignments = scoped_relation(TeachingAssignment).where(staff_member_id: @staff.id).includes(:academic_year, :class_section, :subject).order(created_at: :desc)
      @years = scoped_relation(AcademicYear).order(starts_on: :desc)
      @classes = scoped_relation(ClassSection).active.includes(:academic_year).order(:name)
      @subjects = scoped_relation(Subject).active.order(:name)
      @campuses = scoped_relation(Campus).where("status = 'active' OR id = ?", @staff.campus_id).order(:display_name)
      @can_assign = @staff.teacher? && @staff.employment_status == "active"
      invite_scope = @staff.campus_id.present? ? "campus" : "school"
      @invite_roles = Invitations::Issuer::INVITABLE_ROLES.select { |role| Authorization::RoleCatalogue.allowed_for_scope?(role, invite_scope) }
      if workspace_gate.allow?("invitations.sms.manage")
        @pending_invitation = scoped_relation(Invitation).pending.where(target_staff_member_id: @staff.id).where("expires_at > ?", Time.current).order(created_at: :desc).first
        @expired_invitation = scoped_relation(Invitation).where(target_staff_member_id: @staff.id).where("expires_at <= ? OR status = ?", Time.current, "expired").order(created_at: :desc).first if @pending_invitation.blank? && @staff.user_id.blank?
        @can_invite = @staff.user_id.blank? && @pending_invitation.blank? && @staff.contact_phone_e164.present? && @invite_roles.any?
      end
      @account_access_state = staff_account_access_state
    end

    def staff_account_access_state
      if @staff.user_id.present?
        membership = Membership.active.where(user_id: @staff.user_id, organisation_id: @staff.organisation_id)
          .where(school_id: [ nil, @staff.school_id ]).first
        return :access_suspended if membership.blank? && Membership.where(user_id: @staff.user_id, organisation_id: @staff.organisation_id, status: "suspended").exists?
        return :account_linked
      end
      return :invitation_pending if @pending_invitation.present?
      return :invitation_expired if @expired_invitation.present?

      :not_invited
    end



    def staff_import_preview_notice(preview)
      message = "Preview ready: #{preview.valid_rows} valid, #{preview.invalid_rows} rejected, #{preview.duplicates} existing IDs."
      unsupported = preview.ignored_columns.any? ? " Unsupported assignment columns: #{preview.ignored_columns.join(', ')}." : ""
      if preview.invalid_rows.positive?
        "#{message}#{unsupported} Resolve rejected rows before importing."
      else
        "#{message}#{unsupported} Confirm to import."
      end
    end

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
      authorize_scoped_record!(@staff)
    rescue ActiveRecord::RecordNotFound
      redirect_to workspace_staff_members_path, alert: "Staff member not found."
    end

    def load_directory!
      @directory = People::StaffDirectory.new(
        school: current_school,
        organisation: current_organisation,
        params: params,
        relation: scoped_relation(StaffMember)
      )
      @can_import = workspace_gate.allow?("imports.run")
      @can_export = workspace_gate.allow?("exports.run")
    end

    def staff_params
      params.require(:staff_member).permit(:display_name, :given_name, :family_name, :employee_code, :staff_category, :employment_status, :campus_id, :contact_email, :contact_phone_e164, :notes)
    end
  end
end
