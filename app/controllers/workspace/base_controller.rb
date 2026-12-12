# frozen_string_literal: true

module Workspace
  class BaseController < ApplicationController
    layout "workspace"

    before_action :require_authentication!
    before_action :require_operable_membership!
    before_action :establish_workspace_context
    before_action :load_shell_chrome

    helper_method :workspace_gate, :workspace_nav_items, :workspace_nav_grouped, :workspace_nav_current?,
                  :current_membership, :current_organisation, :current_school, :current_campus,
                  :eligible_workspace_memberships, :institutional_experience, :workspace_persona,
                  :current_workspace, :workspace_switcher_entries

    private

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

    def authorize_workspace!(permission_key)
      workspace_gate.authorize!(permission_key)
    rescue Authorization::Denied => error
      respond_to do |format|
        format.html { redirect_to workspace_path, alert: humanize_auth_denial(error) }
        format.json { render json: { error: "forbidden", reason: error.message }, status: :forbidden }
      end
      false
    end

    def humanize_auth_denial(error)
      case error.message
      when /entitlement/i
        "That solution is not active for this school."
      when /permission not granted/i
        "You do not have permission for that action."
      when /does not cover/i
        "That record is outside your institutional context."
      else
        "You are not authorized to continue."
      end
    end

    def establish_workspace_context
      @current_membership = Auth::SessionManager.operable_membership(current_auth_session.membership)
      @current_organisation = @current_membership.organisation
      @current_school = @current_membership.school
      @current_campus = @current_membership.campus || @current_school&.campuses&.active&.order(:created_at)&.first

      Auth::SessionManager.establish_current!(current_auth_session)
      Current.establish!(
        actor: current_user,
        membership: @current_membership,
        organisation: @current_organisation,
        school: @current_school,
        campus: @current_campus
      )
    end

    def load_shell_chrome
      @page_title = nil
      @breadcrumbs = []
      @back_link = nil
      @eligible_workspace_memberships = eligible_memberships_for(current_user)
      @unread_notifications_count = Notification.for_recipient(current_user).unread.where(organisation_id: [ nil, current_organisation.id ]).count
      @open_tasks_count = BackgroundTask.where(actor_id: current_user.id, organisation_id: [ nil, current_organisation.id ], status: %w[queued running]).count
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
    end

    def current_workspace
      @current_workspace
    end

    def workspace_switcher_entries
      @workspace_switcher_entries || []
    end

    def workspace_nav_items
      @nav_registry.items
    end

    def workspace_nav_grouped
      @nav_registry.grouped
    end

    def workspace_nav_current?(item)
      path = item.path.to_s.split("?", 2).first
      return request.path == path if %w[dashboard finance_core timetable_core].include?(item.key.to_s) || path == workspace_path
      return true if item.key.to_s == "academic_years" && controller_path == "workspace/academic_periods"
      return true if item.key.to_s == "finance_overview" && controller_path == "workspace/finance/foundation"
      return true if item.key.to_s == "finance_inbox" && controller_path.start_with?("workspace/finance/requests")
      return true if item.key.to_s == "timetable_overview" && controller_path.start_with?("workspace/timetable")

      request.path == path || request.path.start_with?("#{path}/")
    end

    def eligible_workspace_memberships
      @eligible_workspace_memberships
    end

    def institutional_experience
      @institutional_experience ||= Institutions::Experience.new(
        organisation: current_organisation,
        membership: current_membership,
        school: current_school,
        gate: workspace_gate
      )
    end

    def workspace_persona
      @workspace_persona ||= Workspace::Persona.new(membership: current_membership)
    end


    def require_operable_membership!
      membership = Auth::SessionManager.operable_membership(current_auth_session&.membership)
      return if membership.present?

      if needs_onboarding?
        redirect_to onboarding_path and return
      end

      if eligible_memberships_for(current_user).any?
        redirect_to institutional_context_path, alert: "Choose a school context to continue." and return
      end

      redirect_to onboarding_path, alert: "Finish school setup to open your workspace."
    end

    def set_page!(title:, breadcrumbs: [])
      @page_title = title
      @breadcrumbs = breadcrumbs.map do |item|
        {
          label: item[:label],
          href: item[:href].presence || item[:path]
        }
      end
      @back_link = back_link_from_breadcrumbs(@breadcrumbs)
    end

    def back_link_from_breadcrumbs(crumbs)
      parent = case crumbs.size
      when 0, 1 then nil
      when 2 then crumbs[0]
      else crumbs[-2]
      end
      return nil if parent.blank? || parent[:href].blank?

      {
        label: "Back to #{parent[:label]}",
        href: parent[:href]
      }
    end
  end
end
