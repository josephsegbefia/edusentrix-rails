# frozen_string_literal: true

module Tasks
  # Actor-scoped background task directory — not an org-wide ops centre.
  class Directory
    TABS = [
      { key: "all", label: "All", icon: "list" },
      { key: "open", label: "Open", icon: "loader" },
      { key: "completed", label: "Completed", icon: "check-square" },
      { key: "failed", label: "Failed", icon: "alert-circle" },
      { key: "cancelled", label: "Cancelled", icon: "ban" }
    ].freeze

    VIEWS = %w[cards table].freeze
    PER_PAGE = 24

    Row = Data.define(:task)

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

    def queue_name
      @params[:queue_name].to_s.strip.presence
    end

    def stats
      [
        Stat.new("total", "Your tasks", @base.count, "Visible to you in this organisation", "list", "violet"),
        Stat.new("open", "Open", @base.where(status: %w[queued running]).count, "Queued or running", "loader", "amber"),
        Stat.new("completed", "Completed", @base.where(status: "completed").count, "Finished successfully", "check-square", "teal"),
        Stat.new("failed", "Failed", @base.where(status: "failed").count, "Need attention", "alert-circle", "rose")
      ]
    end

    def total_count
      @total_count ||= filtered_scope.count
    end

    def total_pages
      [ (total_count + PER_PAGE - 1) / PER_PAGE, 1 ].max
    end

    def rows
      @rows ||= page_scope.map { |task| Row.new(task) }
    end

    def queue_names
      @base.distinct.order(:queue_name).pluck(:queue_name)
    end

    def active_filter_chips
      chips = []
      chips << { label: "Search: #{q}", clear: { q: nil } } if q.present?
      chips << { label: "Queue: #{queue_name}", clear: { queue_name: nil } } if queue_name.present?
      chips
    end

    def query_params(overrides = {})
      {
        tab: tab,
        view: view,
        q: q,
        queue_name: queue_name,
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
        scope = scope.where("LOWER(task_type) LIKE :q OR LOWER(queue_name) LIKE :q OR LOWER(COALESCE(error_message, '')) LIKE :q", q: term)
      end
      scope = scope.where(queue_name: queue_name) if queue_name.present?
      scope
    end

    def apply_tab(scope)
      case tab
      when "open"
        scope.where(status: %w[queued running])
      when "completed", "failed", "cancelled"
        scope.where(status: tab)
      else
        scope
      end
    end

    def page_scope
      filtered_scope.order(created_at: :desc, id: :desc).offset((page - 1) * PER_PAGE).limit(PER_PAGE)
    end

    def advanced_filters_active?
      queue_name.present?
    end

    def normalize_params(params)
      raw =
        if params.respond_to?(:permit)
          params.permit(:tab, :view, :q, :queue_name, :filters, :page).to_h
        else
          params.to_h
        end
      raw.with_indifferent_access
    end
  end
end
