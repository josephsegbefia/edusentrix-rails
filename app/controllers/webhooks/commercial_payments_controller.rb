# frozen_string_literal: true

module Webhooks
  # Provider webhooks for Appsentrix SaaS billing — not school Finance.
  class CommercialPaymentsController < ApplicationController
    skip_forgery_protection

    def create
      payment = Commercial::Payment.find(params.require(:payment_id))
      Commercial::Payments::Verifier.new.call(
        payment: payment,
        provider_reference: params.require(:provider_reference),
        amount_minor: params.require(:amount_minor),
        currency: params.require(:currency),
        event_id: params[:event_id]
      )
      head :ok
    rescue Commercial::Payments::Verifier::Rejected => error
      render json: { error: error.message }, status: :unprocessable_entity
    rescue ActiveRecord::RecordNotFound
      head :not_found
    end
  end
end
