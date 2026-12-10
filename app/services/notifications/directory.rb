# frozen_string_literal: true

module Notifications
  class Directory
    PER_PAGE = 20
    TABS = %w[all unread read].freeze

    def initialize(scope:, params: {})
      @base = scope
      @params = (params.respond_to?(:permit) ? params.permit(:tab, :category, :q, :page, :filters).to_h : params.to_h).with_indifferent_access
    end

    def tab
      TABS.include?(@params[:tab]) ? @params[:tab] : "all"
    end

    def q
      @params[:q].to_s.strip.presence
    end

    def category
      @params[:category].to_s.strip.presence
    end

    def filters_open?
      category.present? || !!ActiveModel::Type::Boolean.new.cast(@params[:filters])
    end

    def page
      @params[:page].to_i.clamp(1, total_pages)
    end

    def total_count
      @total_count ||= filtered_scope.count
    end

    def total_pages
      [ (total_count + PER_PAGE - 1) / PER_PAGE, 1 ].max
    end

    def unread_count
      @unread_count ||= @base.unread.count
    end

    def rows
      @rows ||= filtered_scope.order(created_at: :desc, id: :desc).offset((page - 1) * PER_PAGE).limit(PER_PAGE).to_a
    end

    def categories
      @base.distinct.order(:category).pluck(:category)
    end

    def stats
      total = @base.count
      [
        { label: "All updates", value: total, hint: "For your account", icon: "bell", tone: :violet },
        { label: "Unread", value: unread_count, hint: "Ready for your attention", icon: "mail", tone: :blue },
        { label: "Read", value: total - unread_count, hint: "Already caught up", icon: "check-square", tone: :cyan },
        { label: "Today", value: @base.where(created_at: Time.current.all_day).count, hint: "Updates received today", icon: "calendar-range", tone: :amber }
      ]
    end

    def query_params(overrides = {})
      { tab: tab, q: q, category: category, page: page, filters: filters_open? ? "1" : nil }.merge(overrides).compact_blank
    end

    private

    def filtered_scope
      scope = case tab
      when "unread" then @base.unread
      when "read" then @base.where.not(read_at: nil)
      else @base
      end
      scope = scope.where(category: category) if category
      if q
        term = "%#{Notification.sanitize_sql_like(q)}%"
        scope = scope.where("title ILIKE :term OR body ILIKE :term OR category ILIKE :term", term: term)
      end
      scope
    end
  end
end
