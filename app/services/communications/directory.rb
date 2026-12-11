# frozen_string_literal: true

module Communications
  class Directory
    PER_PAGE = 20
    TABS = %w[all recorded external failed suppressed].freeze

    def initialize(scope:, params:)
      @scope = scope
      @params = params
    end

    def tab
      value = @params[:tab].to_s
      TABS.include?(value) ? value : "all"
    end

    def q
      @params[:q].to_s.strip.presence
    end

    def channel
      @params[:channel].to_s.presence
    end

    def category
      @params[:category].to_s.presence
    end

    def filters_open?
      @params[:filters].present? || channel.present? || category.present?
    end

    def page
      [ @params[:page].to_i, 1 ].max
    end

    def relation
      rel = @scope
      rel = case tab
      when "recorded" then rel.where(status: "simulated")
      when "external" then rel.where(status: %w[accepted sandbox_accepted delivered unknown failed undeliverable])
      when "failed" then rel.where(status: %w[failed undeliverable unknown])
      when "suppressed" then rel.where(status: %w[suppressed cancelled])
      else rel
      end
      rel = rel.where(channel: channel) if channel.present?
      rel = rel.where(category: category) if category.present?
      if q
        rel = rel.where(
          "template_key ILIKE :q OR destination ILIKE :q OR operation_key ILIKE :q OR provider ILIKE :q",
          q: "%#{ActiveRecord::Base.sanitize_sql_like(q)}%"
        )
      end
      rel.order(created_at: :desc)
    end

    def total_count
      @total_count ||= relation.count
    end

    def rows
      @rows ||= relation.offset((page - 1) * PER_PAGE).limit(PER_PAGE).to_a
    end

    def stats
      base = @scope
      [
        { label: "Deliveries", value: base.count, accent: "violet" },
        { label: "Recorded only", value: base.where(status: "simulated").count, accent: "blue" },
        { label: "Provider accepted", value: base.where(status: %w[accepted sandbox_accepted delivered]).count, accent: "teal" },
        { label: "Failed / unknown", value: base.where(status: %w[failed undeliverable unknown]).count, accent: "amber" }
      ]
    end

    def success_rate_label
      external = @scope.where(status: %w[accepted sandbox_accepted delivered failed undeliverable]).count
      return "No external provider evidence yet" if external.zero?

      delivered = @scope.where(status: "delivered").count
      "#{delivered} confirmed of #{external} provider-facing"
    end

    def query_params(overrides = {})
      {
        tab: tab,
        q: q,
        channel: channel,
        category: category,
        filters: filters_open? ? "1" : nil,
        page: page
      }.merge(overrides).compact
    end
  end
end
