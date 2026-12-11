# frozen_string_literal: true

module Workspace
  module Billing
    class CheckoutsController < Workspace::BaseController
      def create
        return unless authorize_workspace!("billing.subscription.manage")

        quote = Commercial::Quote.where(organisation_id: current_organisation.id).find(params.require(:quote_id))
        result = Commercial::Checkout.new(
          actor: current_user,
          organisation: current_organisation,
          school: current_school
        ).call(
          quote: quote,
          client_total_minor: params[:client_total_minor],
          payment_provider: "recorded"
        )

        # Recorded adapter verification is server-side only — never trust redirect alone.
        if params[:simulate_recorded_payment] == "1" && Rails.env.local?
          Commercial::Payments::Verifier.new.call(
            payment: result.payment,
            provider_reference: "recorded-checkout-#{result.payment.id}",
            amount_minor: result.payment.amount_minor,
            currency: result.payment.currency,
            event_id: "checkout-#{result.payment.id}"
          )
        end

        redirect_to workspace_billing_invoice_path(result.invoice), notice: "Checkout recorded. Payment must be verified server-side."
      rescue Commercial::Checkout::Error, Commercial::Payments::Verifier::Rejected => error
        redirect_to workspace_solutions_path, alert: error.message
      end
    end
  end
end
