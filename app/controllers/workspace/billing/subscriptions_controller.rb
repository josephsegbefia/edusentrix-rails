# frozen_string_literal: true

module Workspace
  module Billing
    class SubscriptionsController < Workspace::BaseController
      def index
        return unless authorize_workspace!("billing.subscription.read")

        set_page!(title: "Subscriptions", breadcrumbs: [
          { label: "Home", path: workspace_path },
          { label: "Solutions", path: workspace_solutions_path },
          { label: "Subscriptions" }
        ])
        scope = Commercial::Subscription.where(organisation_id: current_organisation.id)
        scope = scope.where(school_id: [ nil, current_school.id ]) if current_school
        @subscriptions = scope.order(created_at: :desc).includes(:items)
        @can_manage = workspace_gate.allow?("billing.subscription.manage")
      end

      def show
        return unless authorize_workspace!("billing.subscription.read")

        @subscription = find_subscription!
        set_page!(title: "Subscription", breadcrumbs: [
          { label: "Home", path: workspace_path },
          { label: "Subscriptions", path: workspace_billing_subscriptions_path },
          { label: @subscription.id }
        ])
        @can_manage = workspace_gate.allow?("billing.subscription.manage")
      end

      def schedule_cancellation
        return unless authorize_workspace!("billing.subscription.manage")

        subscription = find_subscription!
        Commercial::Subscriptions::Lifecycle.new.schedule_cancellation!(subscription: subscription)
        redirect_to workspace_billing_subscription_path(subscription), notice: "Cancellation scheduled for the end of the paid period."
      rescue Commercial::Subscriptions::Lifecycle::Error => error
        redirect_to workspace_billing_subscription_path(subscription), alert: error.message
      end

      private

      def find_subscription!
        scope = Commercial::Subscription.where(organisation_id: current_organisation.id)
        scope = scope.where(school_id: [ nil, current_school.id ]) if current_school
        scope.find(params[:id])
      end
    end
  end
end
