# frozen_string_literal: true

module Institutions
  class CampusDirectory
    TABS = [
      { key: "all", label: "All", icon: "map-pin" },
      { key: "active", label: "Active", icon: "check-square" },
      { key: "suspended", label: "Suspended", icon: "ban" },
      { key: "archived", label: "Archived", icon: "archive" }
    ].freeze

    VIEWS = %w[cards table].freeze
    PER_PAGE = 24

    Row = Data.define(:campus)

    Stat = Data.define(:key, :label, :value, :hint, :icon, :accent)

    def initialize(scope:, params: {})
      @base = scope
      @params = normalize_params(params)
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
      @params[:page].to_i.clamp(1, total_pages)
    end

    def q
      @params[:q].to_s.strip.presence
    end

    def school_id
      @params[:school_id].presence
    end

    def stats
      [
        Stat.new("total", "Campuses", @base.count, "Visible sites", "map-pin", "violet"),
        Stat.new("active", "Active", @base.active.count, "Open for operations", "check-square", "teal"),
        Stat.new("schools", "Schools", @base.distinct.count(:school_id), "Parent schools represented", "building-2", "blue"),
        Stat.new("suspended", "Suspended", @base.suspended.count, "Temporarily offline", "ban", "amber")
      ]
    end

    def total_count
      @total_count ||= filtered_scope.count
    end

    def total_pages
      [ (total_count + PER_PAGE - 1) / PER_PAGE, 1 ].max
    end

    def rows
      @rows ||= page_scope.map { |campus| Row.new(campus) }
    end

    def active_filter_chips
      chips = []
      chips << { label: "Search: #{q}", clear: { q: nil } } if q.present?
      if school_id.present?
        name = @base.includes(:school).find_by(school_id: school_id)&.school&.display_name || "School"
        chips << { label: "School: #{name}", clear: { school_id: nil } }
      end
      chips
    end

    def query_params(overrides = {})
      {
        tab: tab,
        view: view,
        q: q,
        school_id: school_id,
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
        scope = scope.left_joins(:school).where(
          "LOWER(campuses.display_name) LIKE :q OR LOWER(COALESCE(campuses.location_label, '')) LIKE :q OR LOWER(COALESCE(campuses.address_line, '')) LIKE :q OR LOWER(schools.display_name) LIKE :q",
          q: term
        )
      end
      scope = scope.where(school_id: school_id) if school_id.present?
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
      filtered_scope.includes(:school).order(:display_name, :id).offset((page - 1) * PER_PAGE).limit(PER_PAGE)
    end

    def advanced_filters_active?
      school_id.present?
    end

    def normalize_params(params)
      raw =
        if params.respond_to?(:permit)
          params.permit(:tab, :view, :q, :school_id, :filters, :page).to_h
        else
          params.to_h
        end
      raw.with_indifferent_access
    end
  end
end
