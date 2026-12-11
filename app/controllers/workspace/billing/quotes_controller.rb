# frozen_string_literal: true

module Workspace
  module Billing
    class QuotesController < Workspace::BaseController
      def create
        return unless authorize_workspace!("billing.subscription.manage")

        result = Commercial::Quotation.new(
          actor: current_user,
          organisation: current_organisation,
          school: current_school
        ).call(
          solution_keys: Array(params[:solution_keys]),
          billing_interval: params.require(:billing_interval),
          size_basis: params.require(:size_basis),
          size_value: params[:size_value],
          bundle_code: params[:bundle_code],
          idempotency_key: params[:idempotency_key]
        )
        redirect_to workspace_billing_quote_path(result.quote), notice: "Quote prepared."
      rescue Commercial::Quotation::Error, ActionController::ParameterMissing => error
        redirect_to workspace_solutions_path, alert: error.message
      end

      def show
        return unless authorize_workspace!("billing.subscription.manage")

        @quote = Commercial::Quote.where(organisation_id: current_organisation.id).find(params[:id])
        @quote.mark_expired!
        set_page!(title: "Quote", breadcrumbs: [
          { label: "Home", path: workspace_path },
          { label: "Solutions", path: workspace_solutions_path },
          { label: "Quote" }
        ])
        @can_checkout = @quote.usable? && workspace_gate.allow?("billing.subscription.manage")
      end
    end
  end
end
