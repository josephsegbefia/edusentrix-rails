# frozen_string_literal: true

class InstitutionalContextsController < ApplicationController
  layout :context_layout

  before_action :require_authentication!
  before_action :establish_optional_workspace_chrome

  helper_method :workspace_gate, :workspace_nav_items, :workspace_nav_grouped, :workspace_nav_current?,
                :current_membership, :current_organisation, :current_school, :current_campus,
                :eligible_workspace_memberships, :institutional_experience, :workspace_persona,
                :current_workspace, :workspace_switcher_entries

  def show
    @memberships = eligible_memberships_for(current_user).sort_by { |m| m.school&.display_name || m.organisation.display_name }
    redirect_to after_authentication_path and return if @memberships.empty?

    if @memberships.one?
      if switch_single!(@memberships.first)
        redirect_to destination_for_membership(@memberships.first) and return
      end
    end
  end

  def update
    membership = current_user.memberships.active.find_by(id: params.require(:membership_id))
    operable = Auth::SessionManager.operable_membership(membership)

    unless operable
      redirect_to institutional_context_path, alert: "That school context is not available." and return
    end

    begin
      Auth::SessionManager.switch_membership!(session: current_auth_session, membership: operable)
      Current.clear_institutional_context! if defined?(Current)
      # Force fresh authorization/navigation on next request — do not carry prior-context flash payloads.
      flash.clear
      redirect_to destination_for_membership(operable), notice: "Switched school context. Permissions and navigation were recalculated."
    rescue ArgumentError => e
      redirect_to institutional_context_path, alert: e.message
    end
  end

  private

  def context_layout
    operable_session_membership ? "workspace" : "application"
  end

  def operable_session_membership
    Auth::SessionManager.operable_membership(current_auth_session&.membership)
  end

  def destination_for_membership(membership)
    persona = Workspace::Persona.new(membership: membership)
    return family_root_path if persona.presentation == :guardian

    workspace_path
  end

  def switch_single!(membership)
    Auth::SessionManager.switch_membership!(session: current_auth_session, membership: membership)
    true
  rescue ArgumentError
    false
  end

  def establish_optional_workspace_chrome
    membership = operable_session_membership
    @current_membership = membership
    @current_organisation = membership&.organisation
    @current_school = membership&.school
    @current_campus = membership&.campus || @current_school&.campuses&.active&.order(:created_at)&.first

    if membership
      Auth::SessionManager.establish_current!(current_auth_session)
      Current.establish!(
        actor: current_user,
        membership: @current_membership,
        organisation: @current_organisation,
        school: @current_school,
        campus: @current_campus
      )
    end

    @page_title = "Choose school"
    @breadcrumbs = []
    @back_link = nil
    @eligible_workspace_memberships = eligible_memberships_for(current_user)
    org_id = current_organisation&.id
    @unread_notifications_count = if org_id
      Notification.for_recipient(current_user).unread.where(organisation_id: [ nil, org_id ]).count
    else
      0
    end
    @open_tasks_count = if org_id
      BackgroundTask.where(actor_id: current_user.id, organisation_id: [ nil, org_id ], status: %w[queued running]).count
    else
      0
    end

    if current_membership
      @nav_registry = Navigation::Registry.new(
        gate: workspace_gate,
        helpers: self,
        membership: current_membership,
        organisation: current_organisation,
        school: current_school,
        request_path: request.path
      )
      @current_workspace = @nav_registry.workspace
      @workspace_switcher_entries = @nav_registry.availability.switcher_entries
      @institutional_experience = @nav_registry.experience
    else
      @nav_registry = nil
      @current_workspace = nil
      @workspace_switcher_entries = []
      @institutional_experience = nil
    end
  end

  def current_workspace
    @current_workspace
  end

  def workspace_switcher_entries
    @workspace_switcher_entries || []
  end

  def current_membership
    @current_membership
  end

  def current_organisation
    @current_organisation
  end

  def current_school
    @current_school
  end

  def current_campus
    @current_campus
  end

  def workspace_gate
    @workspace_gate ||= Authorization::Gate.new(
      actor: current_user,
      membership: current_membership,
      organisation: current_organisation,
      school: current_school,
      campus: current_campus
    )
  end

  def workspace_nav_items
    @nav_registry&.items || []
  end

  def workspace_nav_grouped
    @nav_registry&.grouped || {}
  end

  def workspace_nav_current?(_item)
    false
  end

  def eligible_workspace_memberships
    @eligible_workspace_memberships || []
  end

  def institutional_experience
    @institutional_experience
  end

  def workspace_persona
    return nil unless current_membership

    @workspace_persona ||= Workspace::Persona.new(membership: current_membership)
  end
end
