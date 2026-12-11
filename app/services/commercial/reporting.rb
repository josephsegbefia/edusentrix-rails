# frozen_string_literal: true

module Commercial
  # Authorized metrics only. Currencies never silently combined.
  class Reporting
    Metric = Data.define(:key, :label, :value, :currency)

    def initialize(scope: Subscription.all)
      @subscriptions = scope
    end

    def snapshot
      {
        active_paying_institutions: active_subscriptions.select(:organisation_id).distinct.count,
        active_subscriptions: active_subscriptions.count,
        recurring_by_currency: recurring_by_currency,
        upcoming_renewals: upcoming_renewals_count,
        cancellations: @subscriptions.where(status: %w[cancelled cancellation_scheduled]).count,
        outstanding_invoices_by_currency: outstanding_by_currency,
        revenue_collected_by_currency: collected_by_currency
      }
    end

    def metrics
      snap = snapshot
      list = [
        Metric.new("active_institutions", "Active paying institutions", snap[:active_paying_institutions], nil),
        Metric.new("active_subscriptions", "Active subscriptions", snap[:active_subscriptions], nil),
        Metric.new("upcoming_renewals", "Upcoming renewals", snap[:upcoming_renewals], nil),
        Metric.new("cancellations", "Cancellations / scheduled", snap[:cancellations], nil)
      ]
      snap[:recurring_by_currency].each do |currency, minor|
        list << Metric.new("recurring_#{currency}", "Recurring (#{currency})", minor, currency)
      end
      snap[:outstanding_invoices_by_currency].each do |currency, minor|
        list << Metric.new("outstanding_#{currency}", "Outstanding (#{currency})", minor, currency)
      end
      list
    end

    private

    def active_subscriptions
      @subscriptions.where(status: %w[active cancellation_scheduled grace])
    end

    def recurring_by_currency
      totals = Hash.new(0)
      active_subscriptions.includes(:items).find_each do |sub|
        sub.items.each { |item| totals[item.currency] += item.unit_amount_minor * item.quantity }
      end
      totals
    end

    def upcoming_renewals_count
      active_subscriptions.where("current_period_end IS NOT NULL AND current_period_end <= ?", 30.days.from_now).count
    end

    def outstanding_by_currency
      Invoice.where(status: "open").group(:currency).sum(Arel.sql("total_minor - amount_paid_minor"))
    end

    def collected_by_currency
      Payment.where(status: "verified").group(:currency).sum(:amount_minor)
    end
  end
end
