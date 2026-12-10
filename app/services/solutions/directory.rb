# frozen_string_literal: true

module Solutions
  # Catalogue directory — interests and entitlements only; never invents purchase state.
  class Directory
    TABS = [
      { key: "all", label: "All", icon: "layers" },
      { key: "interested", label: "Saved interests", icon: "heart" },
      { key: "entitled", label: "Active access", icon: "shield-check" },
      { key: "not_interested", label: "Explore more", icon: "circle" }
    ].freeze

    VIEWS = %w[cards table].freeze

    Row = Data.define(:entry, :interested, :entitled, :implemented)

    Stat = Data.define(:key, :label, :value, :hint, :icon, :accent)

    def self.priority_label(priority)
      { "P1" => "First releases", "P2" => "Later releases", "P0/P2" => "Learning roadmap" }.fetch(priority, priority)
    end

    def initialize(entries:, interests:, entitlements:, params: {})
      @entries = Array(entries)
      @interests = Array(interests).map(&:to_s)
      @entitlements = Array(entitlements).map(&:to_s)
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

    def q
      @params[:q].to_s.strip.presence
    end

    def priority
      @params[:priority].to_s.strip.presence
    end

    def stats
      [
        Stat.new("total", "Catalogue", @entries.size, "Tools for school life", "layers", "violet"),
        Stat.new("interested", "Interests saved", @interests.size, "Preferences only — not subscriptions", "heart", "rose"),
        Stat.new("entitled", "Active access", @entitlements.size, "Enabled for your school", "shield-check", "teal"),
        Stat.new("planned", "On the roadmap", @entries.count { |e| e.implementation_status == "planned" }, "Explore and save your interests", "clock", "amber")
      ]
    end

    def total_count
      filtered_entries.size
    end

    def rows
      @rows ||= filtered_entries.map { |entry| present_row(entry) }
    end

    def active_filter_chips
      chips = []
      chips << { label: "Search: #{q}", clear: { q: nil } } if q.present?
      chips << { label: "Release group: #{self.class.priority_label(priority)}", clear: { priority: nil } } if priority.present?
      chips
    end

    def query_params(overrides = {})
      {
        tab: tab,
        view: view,
        q: q,
        priority: priority,
        filters: filters_open? ? "1" : nil
      }.merge(overrides).compact_blank
    end

    def priorities
      @entries.map(&:release_priority).uniq.sort
    end

    private

    def filtered_entries
      list = @entries
      list = case tab
      when "interested"
        list.select { |entry| @interests.include?(entry.key) }
      when "entitled"
        list.select { |entry| @entitlements.include?(entry.key) }
      when "not_interested"
        list.reject { |entry| @interests.include?(entry.key) }
      else
        list
      end

      if q.present?
        term = q.downcase
        list = list.select do |entry|
          entry.name.downcase.include?(term) ||
            entry.key.downcase.include?(term) ||
            entry.tagline.downcase.include?(term) ||
            entry.description.downcase.include?(term)
        end
      end

      list = list.select { |entry| entry.release_priority == priority } if priority.present?
      list
    end

    def present_row(entry)
      Row.new(
        entry,
        @interests.include?(entry.key),
        @entitlements.include?(entry.key),
        Solutions::Catalogue.implemented?(entry.key)
      )
    end

    def advanced_filters_active?
      priority.present?
    end

    def normalize_params(params)
      raw =
        if params.respond_to?(:permit)
          params.permit(:tab, :view, :q, :priority, :filters).to_h
        else
          params.to_h
        end
      raw.with_indifferent_access
    end
  end
end
