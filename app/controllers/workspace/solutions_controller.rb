# frozen_string_literal: true

module Workspace
  class SolutionsController < BaseController
    def index
      return unless authorize_workspace!("billing.subscription.read")

      set_page!(title: "Solutions", breadcrumbs: [
        { label: "Home", path: workspace_path },
        { label: "Solutions" }
      ])
      @directory = Solutions::Directory.new(
        entries: Solutions::Catalogue.all,
        interests: Array(current_school&.solution_interests),
        entitlements: active_entitlement_keys,
        params: params
      )
      @can_toggle_interest = current_school.present? && workspace_gate.allow?("school.settings.manage")
    end

    def show
      return unless authorize_workspace!("billing.subscription.read")

      @entry = Solutions::Catalogue.fetch(params[:id])
      set_page!(title: @entry.name, breadcrumbs: [
        { label: "Home", path: workspace_path },
        { label: "Solutions", path: workspace_solutions_path },
        { label: @entry.name }
      ])
      @interested = Array(current_school&.solution_interests).include?(@entry.key)
      @entitled = active_entitlement_keys.include?(@entry.key)
      @implemented = Solutions::Catalogue.implemented?(@entry.key)
      @can_toggle_interest = current_school.present? && workspace_gate.allow?("school.settings.manage")
    rescue KeyError
      redirect_to workspace_solutions_path, alert: "Unknown solution."
    end

    def toggle_interest
      return unless authorize_workspace!("billing.subscription.read")
      return unless authorize_workspace!("school.settings.manage")

      entry = Solutions::Catalogue.fetch(params[:id])
      raise Authorization::Denied, "school context required" if current_school.blank?

      interests = Array(current_school.solution_interests)
      if interests.include?(entry.key)
        interests -= [ entry.key ]
        notice = "#{entry.name} removed from your interests."
      else
        interests |= [ entry.key ]
        notice = "#{entry.name} saved as an interest. This is not a subscription."
      end

      Institutions::SchoolUpdater.new(actor: current_user, membership: current_membership)
                                 .update!(current_school, solution_interests: interests)

      # Never create SolutionEntitlement from interest toggles.
      redirect_back fallback_location: workspace_solution_path(entry.key), notice: notice
    rescue KeyError, Authorization::Denied, Institutions::SchoolUpdater::Error => error
      redirect_to workspace_solutions_path, alert: error.message
    end

    private

    def active_entitlement_keys
      scope = SolutionEntitlement.active.where(organisation_id: current_organisation.id)
      scope = scope.where(school_id: [ nil, current_school.id ]) if current_school
      scope.where.not(solution_key: "commercial").pluck(:solution_key)
    end
  end
end
