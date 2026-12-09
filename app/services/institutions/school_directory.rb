# frozen_string_literal: true

module Institutions
  class SchoolDirectory
    TABS = [
      { key: "all", label: "All", icon: "building-2" },
      { key: "active", label: "Active", icon: "check-square" },
      { key: "suspended", label: "Suspended", icon: "ban" },
      { key: "archived", label: "Archived", icon: "archive" }
    ].freeze

    VIEWS = %w[cards table].freeze
    PER_PAGE = 24

    Row = Data.define(:school, :campus_count)

    Stat = Data.define(:key, :label, :value, :hint, :icon, :accent)

    def initialize(scope:, params: {})
      @base = scope
      @params = normalize_params(params)
      @campus_counts = nil
    end

    def tab
      key = @params[:tab].to_s
      TABS.any? { |tab| tab[:key] == key } ? key : "all"
    end

    def view
      VIEWS.include?(@params[:view].to_s) ? @params[:view].to_s : "cards"
    end

    def filters_open?
      ActiveModel::Type::Boolean.new.cast(@params[:filters]) || advanced_filters_active?
    end

    def page
      [ @params[:page].to_i, 1 ].max
    end

    def q
      @params[:q].to_s.strip.presence
    end

    def classification
      value = @params[:classification].to_s
      School::CLASSIFICATIONS.include?(value) ? value : nil
    end

    def stats
      [
        Stat.new("total", "Schools", @base.count, "Visible in your context", "building-2", "violet"),
        Stat.new("active", "Active", @base.active.count, "Operational schools", "check-square", "teal"),
        Stat.new("campuses", "Campuses", Campus.where(school_id: @base.select(:id)).count, "Sites across these schools", "map-pin", "blue"),
        Stat.new("suspended", "Suspended", @base.suspended.count, "Temporarily offline", "ban", "amber")
      ]
    end

    def total_count
      filtered_scope.count
    end

    def total_pages
      [ (total_count.to_f / PER_PAGE).ceil, 1 ].max
    end

    def rows
      @rows ||= page_scope.map { |school| Row.new(school, campus_counts[school.id] || 0) }
    end

    def active_filter_chips
      chips = []
      chips << { label: "Search: #{q}", clear: { q: nil } } if q.present?
      chips << { label: "Type: #{classification.humanize}", clear: { classification: nil } } if classification.present?
      chips
    end

    def query_params(overrides = {})
      {
        tab: tab,
        view: view,
        q: q,
        classification: classification,
        filters: filters_open? ? "1" : nil,
        page: page
      }.merge(overrides).compact_blank
    end

    private

    def filtered_scope
      scope = @base
      scope = apply_tab(scope)
      if q.present?
        term = "%#{q.downcase}%"
        scope = scope.where(
          "LOWER(schools.display_name) LIKE :q OR LOWER(COALESCE(schools.contact_email, '')) LIKE :q OR LOWER(schools.country_code) LIKE :q",
          q: term
        )
      end
      scope = scope.where(school_classification: classification) if classification.present?
      scope
    end

    def apply_tab(scope)
      case tab
      when "active" then scope.active
      when "suspended" then scope.suspended
      when "archived" then scope.archived
      else scope
      end
    end

    def page_scope
      filtered_scope.order(:display_name).offset((page - 1) * PER_PAGE).limit(PER_PAGE)
    end

    def campus_counts
      @campus_counts ||= Campus.where(school_id: @base.select(:id)).group(:school_id).count
    end

    def advanced_filters_active?
      classification.present?
    end

    def normalize_params(params)
      raw =
        if params.respond_to?(:permit)
          params.permit(:tab, :view, :q, :classification, :filters, :page).to_h
        else
          params.to_h
        end
      raw.with_indifferent_access
    end
  end
end
