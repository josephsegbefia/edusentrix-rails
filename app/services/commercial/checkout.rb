# frozen_string_literal: true

module Commercial
  # Creates draft/open invoice from a usable quote. Does not trust client amounts.
  class Checkout
    Error = Class.new(StandardError)
    Unavailable = Class.new(Error)

    Result = Data.define(:invoice, :subscription, :payment)

    def initialize(actor:, organisation:, school: nil)
      @actor = actor
      @organisation = organisation
      @school = school
    end

    def call(quote:, client_total_minor: nil, payment_provider: "recorded")
      quote.mark_expired!
      raise Unavailable, "quote expired or unusable" unless quote.usable?
      raise Unavailable, "quote organisation mismatch" unless quote.organisation_id == @organisation.id
      raise Unavailable, "client total rejected" if !client_total_minor.nil? && client_total_minor.to_i != quote.total_minor

      ApplicationRecord.transaction do
        subscription = Subscription.create!(
          billing_account: quote.billing_account,
          organisation: @organisation,
          school: @school || quote.school,
          status: "pending_activation",
          scope_type: (quote.school_id.present? ? "school" : "organisation"),
          source_quote: quote,
          idempotency_key: "sub-from-quote-#{quote.id}",
          metadata: { checkout_actor_id: @actor&.id }
        )

        quote.line_items.each do |line|
          subscription.items.create!(
            solution_key: line.fetch("solution_key"),
            unit_amount_minor: line.fetch("amount_minor"),
            currency: quote.currency,
            billing_interval: quote.billing_interval,
            quantity: line.fetch("quantity", 1),
            price_id: line.dig("price_snapshot", "price_id"),
            price_snapshot: line.fetch("price_snapshot", {})
          )
        end

        invoice = Invoice.create!(
          billing_account: quote.billing_account,
          organisation: @organisation,
          school: subscription.school,
          subscription: subscription,
          quote: quote,
          invoice_number: InvoiceNumbers.next!,
          currency: quote.currency,
          subtotal_minor: quote.subtotal_minor,
          discount_minor: quote.discount_minor,
          tax_minor: quote.tax_minor,
          total_minor: quote.total_minor,
          amount_paid_minor: 0,
          status: "open",
          finalized_at: Time.current,
          due_at: Time.current + 7.days,
          line_items: quote.line_items,
          price_snapshots: quote.line_items.map { |line| line["price_snapshot"] }
        )

        quote.update!(status: "accepted")

        payment = Payments::Initiator.new.call(
          invoice: invoice,
          provider: payment_provider,
          environment: Payments::Environment.current
        )

        Result.new(invoice, subscription, payment)
      end
    rescue ActiveRecord::RecordNotUnique
      existing = Subscription.find_by(idempotency_key: "sub-from-quote-#{quote.id}")
      raise Unavailable, "checkout already started" unless existing

      Result.new(existing.invoices.order(:created_at).last, existing, existing.invoices.order(:created_at).last&.payments&.order(:created_at)&.last)
    end
  end
end
