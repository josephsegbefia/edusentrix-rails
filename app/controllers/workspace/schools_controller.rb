# frozen_string_literal: true

module Workspace
  class SchoolsController < BaseController
    before_action :set_school, only: %i[show edit update logo]

    def index
      return unless authorize_workspace!("school.settings.manage")

      if institutional_experience.show_school_profile_nav? && current_school.present?
        redirect_to workspace_school_path(current_school) and return
      end

      set_page!(title: "Schools", breadcrumbs: [ { label: "Home", path: workspace_path }, { label: "Schools" } ])
      @directory = Institutions::SchoolDirectory.new(scope: visible_schools, params: params)
      @can_create = workspace_gate.allow?("schools.create")
    end

    def show
      return unless authorize_workspace!("school.settings.manage")

      prepare_school_profile!(edit_open: ActiveModel::Type::Boolean.new.cast(params[:edit]) || @edit_open)
    end

    def new
      return unless authorize_workspace!("schools.create")

      set_page!(title: "Add school", breadcrumbs: [
        { label: "Home", path: workspace_path },
        { label: "Schools", path: workspace_schools_path },
        { label: "Add school" }
      ])
      @school = current_organisation.schools.new(
        country_code: current_organisation.country_code,
        timezone: current_organisation.default_timezone
      )
      @countries = CountryConfiguration.order(:display_name)
    end

    def create
      return unless authorize_workspace!("schools.create")

      @school = Institutions::SchoolCreator.new(actor: current_user, membership: current_membership)
                                           .create!(school_params.to_h.symbolize_keys)
      redirect_to workspace_school_path(@school), notice: "School created."
    rescue Institutions::SchoolCreator::Error, Authorization::Denied, KeyError => error
      flash.now[:alert] = error.message
      @school = current_organisation.schools.new(school_params)
      @countries = CountryConfiguration.order(:display_name)
      render :new, status: :unprocessable_entity
    end

    def edit
      return unless authorize_workspace!("school.settings.manage")

      redirect_to workspace_school_path(@school, edit: 1)
    end

    def update
      return unless authorize_workspace!("school.settings.manage")

      updater = Institutions::SchoolUpdater.new(actor: current_user, membership: current_membership)
      updater.update!(@school, school_params.to_h.symbolize_keys)

      notice = "School updated."
      if params[:logo].present?
        if workspace_gate.allow?("files.upload")
          upload = params[:logo]
          updater.attach_logo!(
            @school,
            io: upload.tempfile,
            filename: upload.original_filename,
            content_type: upload.content_type
          )
          notice = "School and logo updated."
        else
          notice = "School updated. Logo was skipped — you need file upload permission."
        end
      end

      redirect_to workspace_school_path(@school), notice: notice
    rescue Institutions::SchoolUpdater::Error, Authorization::Denied, ActiveRecord::RecordInvalid, ArgumentError => error
      flash.now[:alert] = error.message
      @edit_open = true
      prepare_school_profile!(edit_open: true)
      render :show, status: :unprocessable_entity
    end

    def logo
      return unless authorize_workspace!("files.upload")

      upload = params.require(:logo)
      Institutions::SchoolUpdater.new(actor: current_user, membership: current_membership)
                                 .attach_logo!(@school, io: upload.tempfile, filename: upload.original_filename, content_type: upload.content_type)
      redirect_to workspace_school_path(@school, edit: 1), notice: "School logo updated."
    rescue Institutions::SchoolUpdater::Error, Authorization::Denied, ArgumentError => error
      redirect_to workspace_school_path(@school, edit: 1), alert: error.message
    end

    private

    def set_school
      @school = visible_schools.find(params[:id])
    rescue ActiveRecord::RecordNotFound
      redirect_to workspace_schools_path, alert: "School not found in your context."
    end

    def prepare_school_profile!(edit_open: false)
      crumbs = [ { label: "Home", path: workspace_path } ]
      if institutional_experience.show_schools_directory?
        crumbs << { label: "Schools", path: workspace_schools_path }
      end
      crumbs << { label: @school.display_name }
      set_page!(title: @school.display_name, breadcrumbs: crumbs)
      @edit_open = edit_open
      @experience = institutional_experience
      @campuses = @school.campuses.order(:display_name).limit(8)
      @campus_count = @school.campuses.count
      @countries = CountryConfiguration.order(:display_name)
      @curriculum_note = Localization::EducationPacks.curriculum_note_for(@school.country_code)
      @profile_stats = [
        {
          label: "Campuses",
          value: @campus_count,
          hint: "Sites under this school",
          icon: "map-pinned",
          accent: "amber"
        },
        {
          label: "Status",
          value: @school.status.humanize,
          hint: "Current school status",
          icon: "shield-check",
          accent: (@school.active? ? "violet" : "amber")
        },
        {
          label: "Classification",
          value: @school.school_classification.humanize,
          hint: "School type",
          icon: "graduation-cap",
          accent: "blue"
        },
        {
          label: "Country",
          value: @school.country_code,
          hint: @school.timezone,
          icon: "landmark",
          accent: "teal"
        }
      ]
    end

    def visible_schools
      if current_membership.scope_type == "organisation"
        current_organisation.schools
      else
        current_organisation.schools.where(id: current_school&.id)
      end
    end

    def school_params
      params.require(:school).permit(
        :display_name, :school_classification, :country_code, :timezone,
        :contact_email, :contact_phone_e164, :contact_address
      )
    end
  end
end
