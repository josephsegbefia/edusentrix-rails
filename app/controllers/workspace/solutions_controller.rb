# frozen_string_literal: true

module Workspace
  class SolutionsController < BaseController
    def index
      return unless authorize_workspace!("billing.subscription.read")

      set_page!(title: "Solutions", breadcrumbs: [
        { label: "Home", path: workspace_path },
        { label: "Solutions" }
      ])
      @subscriptions = commercial_subscriptions
      @directory = Solutions::Directory.new(
        entries: Solutions::Catalogue.all,
        interests: Array(current_school&.solution_interests),
        entitlements: active_entitlement_keys,
        params: params
      )
      @marketplace_states = Commercial::ProductCatalogue.all_states(
        entitlements: active_entitlement_keys,
        interests: Array(current_school&.solution_interests),
        subscriptions: @subscriptions
      ).index_by(&:key)
      @can_toggle_interest = current_school.present? && workspace_gate.allow?("school.settings.manage")
      @can_manage_billing = workspace_gate.allow?("billing.subscription.manage")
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
      @implemented = Commercial::ImplementationAvailability.implemented?(@entry.key)
      @commercial = Commercial::ProductCatalogue.state_for(
        @entry.key,
        entitlements: active_entitlement_keys,
        interests: Array(current_school&.solution_interests),
        subscriptions: commercial_subscriptions
      )
      @can_toggle_interest = current_school.present? && workspace_gate.allow?("school.settings.manage")
      @can_manage_billing = workspace_gate.allow?("billing.subscription.manage")
      @published_price = published_price_for(@entry.key)
    rescue KeyError
      redirect_to workspace_solutions_path, alert: "Unknown solution."
    end

    def quote
      return unless authorize_workspace!("billing.subscription.manage")

      entry = Solutions::Catalogue.fetch(params[:id])
      unless Solutions::Catalogue.available_for_purchase?(entry.key)
        redirect_to workspace_solution_path(entry.key), alert: "This solution is not available to subscribe."
        return
      end

      result = Commercial::Quotation.new(
        actor: current_user,
        organisation: current_organisation,
        school: current_school
      ).call(
        solution_keys: [ entry.key ],
        billing_interval: params[:billing_interval].presence || "term",
        size_basis: params[:size_basis].presence || (params[:size_value].present? ? "declared" : "measured"),
        size_value: params[:size_value]
      )
      redirect_to workspace_billing_quote_path(result.quote)
    rescue KeyError, Commercial::Quotation::Error => error
      redirect_to workspace_solutions_path, alert: error.message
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

    def commercial_subscriptions
      scope = Commercial::Subscription.where(organisation_id: current_organisation.id)
      scope = scope.where(school_id: [ nil, current_school.id ]) if current_school
      scope.includes(:items).to_a
    end

    def published_price_for(solution_key)
      account = Commercial::BillingAccounts.ensure!(organisation: current_organisation, school: current_school)
      book = Commercial::PriceBook.published.find_by(market_code: account.market_code, currency: account.currency)
      return nil unless book&.covers?

      book.prices.find_by(solution_key: solution_key, size_band: "up_to_200", billing_interval: "term", interval_count: 1)
    end
  end
end
