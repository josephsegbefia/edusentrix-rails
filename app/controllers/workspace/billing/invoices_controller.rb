# frozen_string_literal: true

module Workspace
  module Billing
    class InvoicesController < Workspace::BaseController
      def index
        return unless authorize_workspace!("billing.invoices.read")

        set_page!(title: "Billing history", breadcrumbs: [
          { label: "Home", path: workspace_path },
          { label: "Billing history" }
        ])
        scope = Commercial::Invoice.where(organisation_id: current_organisation.id)
        scope = scope.where(school_id: [ nil, current_school.id ]) if current_school
        @invoices = scope.order(created_at: :desc)
      end

      def show
        return unless authorize_workspace!("billing.invoices.read")

        @invoice = Commercial::Invoice.where(organisation_id: current_organisation.id).find(params[:id])
        set_page!(title: @invoice.invoice_number, breadcrumbs: [
          { label: "Home", path: workspace_path },
          { label: "Billing history", path: workspace_billing_invoices_path },
          { label: @invoice.invoice_number }
        ])
        @payments = @invoice.payments.order(created_at: :desc)
      end
    end
  end
end
