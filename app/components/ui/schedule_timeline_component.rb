# frozen_string_literal: true

module Ui
  # Chronological school-day timeline. Labels carry meaning — colour is secondary.
  # Daily Schedules does not offer multi-period selection or structural period combining;
  # extended subject lessons belong to Timetable.
  class ScheduleTimelineComponent < ApplicationComponent
    KINDS = {
      "ordinary_teaching" => { label: "Teaching", tone: "teaching", icon: "book-open" },
      "flexible_teaching" => { label: "Teaching window", tone: "flexible", icon: "clock" },
      "break" => { label: "Break", tone: "break", icon: "clock" },
      "meal" => { label: "Meal", tone: "meal", icon: "utensils" },
      "assembly" => { label: "Assembly", tone: "activity", icon: "users" },
      "registration" => { label: "Registration", tone: "activity", icon: "clipboard-list" },
      "worship" => { label: "Worship", tone: "activity", icon: "heart" },
      "sports" => { label: "Sports", tone: "activity", icon: "activity" },
      "reading" => { label: "Reading", tone: "activity", icon: "book-open" },
      "transition" => { label: "Between lessons", tone: "transition", icon: "layers" },
      "arrival" => { label: "Arrival", tone: "boundary", icon: "log-in" },
      "dismissal" => { label: "Dismissal", tone: "boundary", icon: "log-out" },
      "custom" => { label: "Activity", tone: "activity", icon: "sparkles" },
      "unallocated" => { label: "Unallocated time", tone: "free", icon: "clock" },
      "protected_non_teaching" => { label: "Protected", tone: "activity", icon: "shield-check" }
    }.freeze

    def initialize(intervals:, opens_at: nil, closes_at: nil, compact: false, editable: false, duration_only: false, activities: [], **html)
      # Legacy kwargs ignored: selectable / combined_units / selected_units (removed from Core Daily Schedules).
      html = html.except(:selectable, :combined_units, :selected_units)
      @intervals = Array(intervals)
      @opens_at = opens_at
      @closes_at = closes_at
      @compact = compact
      @editable = editable
      @duration_only = duration_only
      @activities = Array(activities)
      @html = html
    end

    def call
      content_tag(
        :div,
        class: token_list(
          "es-schedule-timeline",
          { "es-schedule-timeline--compact" => @compact },
          { "es-schedule-timeline--dense" => !@compact },
          { "es-schedule-timeline--editable" => @editable },
          @html.delete(:class)
        ),
        **@html
      ) do
        safe_join([
          (content_tag(:p, "School day · #{@opens_at}–#{@closes_at}", class: "es-schedule-timeline__caption") if @opens_at && @closes_at),
          content_tag(:ol, class: "es-schedule-timeline__list") do
            safe_join(normalized.map { |row| interval_item(row) })
          end
        ].compact)
      end
    end

    private

    def normalized
      @intervals.map do |raw|
        row = raw.respond_to?(:deep_symbolize_keys) ? raw.deep_symbolize_keys : raw.symbolize_keys
        meta = KINDS[row[:classification].to_s] || { label: row[:classification].to_s.humanize, tone: "activity", icon: "sparkles" }
        row.merge(kind_label: meta[:label], tone: meta[:tone], icon: meta[:icon])
      end.sort_by { |r| parse_minutes(r[:starts_at_local]) }
    end

    def interval_item(row)
      duration = row[:duration_minutes].to_i
      meta = meta_for(row, duration)
      activity = activity_for(row)
      unit = row[:period_unit].presence

      content_tag(
        :li,
        class: token_list(
          "es-schedule-timeline__item",
          "es-schedule-timeline__item--#{row[:tone]}"
        ),
        data: {
          classification: row[:classification],
          period_unit: unit,
          activity_id: activity&.dig("id") || activity&.dig(:id)
        }.compact
      ) do
        safe_join([
          content_tag(:div, class: "es-schedule-timeline__times") do
            if row[:starts_at_local] == row[:ends_at_local] || duration.zero?
              content_tag(:span, row[:starts_at_local], class: "es-schedule-timeline__range")
            else
              content_tag(:span, "#{row[:starts_at_local]}–#{row[:ends_at_local]}", class: "es-schedule-timeline__range")
            end
          end,
          content_tag(:div, class: "es-schedule-timeline__identity", "aria-hidden": true) do
            safe_join([
              tag.span(class: "es-schedule-timeline__accent", style: "--es-schedule-cat: #{accent_color(row[:tone])}"),
              content_tag(:span, class: "es-schedule-timeline__icon") do
                render(Ui::IconComponent.new(name: row[:icon], size: :sm))
              end
            ])
          end,
          content_tag(:div, class: "es-schedule-timeline__body") do
            safe_join([
              content_tag(:div, class: "es-schedule-timeline__copy") do
                safe_join([
                  content_tag(:p, label_for(row), class: "es-schedule-timeline__label"),
                  (content_tag(:p, meta, class: "es-schedule-timeline__meta") if meta.present?)
                ].compact)
              end,
              content_tag(:div, class: "es-schedule-timeline__trail") do
                safe_join([
                  (content_tag(:span, "#{duration} min", class: "es-schedule-timeline__duration") if duration.positive?),
                  (@editable ? row_actions(row, activity) : nil)
                ].compact)
              end
            ].compact)
          end
        ].compact)
      end
    end

    def label_for(row)
      row[:label].presence || row[:kind_label]
    end

    def accent_color(tone)
      {
        "teaching" => "#7c3aed",
        "flexible" => "#0f766e",
        "break" => "#d97706",
        "meal" => "#ea580c",
        "activity" => "#2563eb",
        "transition" => "#94a3b8",
        "free" => "#cbd5e1",
        "boundary" => "#64748b"
      }[tone.to_s] || "#94a3b8"
    end

    def row_actions(row, activity)
      items = action_items_for(row, activity)
      return nil if items.blank?

      render(
        Ui::ActionMenuComponent.new(
          trigger_label: "Row actions",
          trigger_icon: "more-horizontal",
          trigger_variant: :ghost,
          icon_only: true,
          align: :end,
          id: "timeline-row-#{row[:classification]}-#{row[:starts_at_local]}-#{row[:period_unit] || row[:label].to_s.parameterize}",
          class: "es-schedule-timeline__menu",
          items: items
        )
      )
    end

    def action_items_for(row, activity)
      classification = row[:classification].to_s
      items = []

      if activity.present?
        activity_id = activity["id"] || activity[:id]
        items << {
          label: "Edit",
          icon: "pencil",
          data: {
            action: "daily-schedule-editor#editActivity",
            activity_id: activity_id
          }
        }
        items << {
          label: "Remove",
          icon: "archive",
          data: {
            action: "daily-schedule-editor#removeActivity",
            activity_id: activity_id
          }
        }
      end

      if classification == "unallocated"
        items << {
          label: "Add activity here",
          icon: "plus",
          data: { action: "daily-schedule-editor#openActivityDialog" }
        }
      end

      items
    end

    def activity_for(row)
      return nil unless @editable

      classification = row[:classification].to_s
      return nil if classification.in?(%w[ordinary_teaching flexible_teaching transition unallocated])

      label = row[:label].to_s
      starts = row[:starts_at_local].to_s
      @activities.find do |raw|
        act = raw.respond_to?(:deep_stringify_keys) ? raw.deep_stringify_keys : raw.stringify_keys
        next false if act["classification"].to_s != classification && !(classification == "custom" && act["classification"].to_s == "custom")

        act_label = act["label"].to_s
        next true if act_label.present? && act_label == label
        next true if act["placement_rule"].to_s == "fixed" && act["starts_at"].to_s == starts

        false
      end
    end

    def meta_for(row, duration)
      return nil if @duration_only
      return nil if duration <= 0 && row[:classification].to_s.in?(%w[arrival dismissal])
      return "#{row[:kind_label]} · #{duration} min" if duration.positive? && row[:classification].to_s != "ordinary_teaching"
      return "#{duration} min" if duration.positive?

      row[:kind_label]
    end

    def parse_minutes(hhmm)
      return 0 if hhmm.blank?

      h, m = hhmm.to_s.split(":").map(&:to_i)
      (h * 60) + m
    end
  end
end
