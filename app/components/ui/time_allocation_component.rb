# frozen_string_literal: true

module Ui
  # Accessible allocation bar. Durations share one explicitly labelled window.
  class TimeAllocationComponent < ApplicationComponent
    LABELS = {
      "teaching" => "Teaching",
      "activities" => "Other activities",
      "breaks" => "Breaks",
      "meals" => "Meals",
      "transitions" => "Between lessons",
      "free" => "Free time",
      "unconfigured" => "Not configured yet"
    }.freeze

    def initialize(allocation:, starts_at:, ends_at:)
      @allocation = allocation || {}
      @starts_at = starts_at
      @ends_at = ends_at
    end

    def call
      positive = LABELS.keys.filter_map do |key|
        minutes = @allocation[key].to_i
        [key, LABELS[key], minutes] if minutes.positive?
      end
      return if positive.empty?

      total = if @allocation["window_minutes"].to_i.positive?
        @allocation["window_minutes"].to_i
      else
        positive.sum { |(_, _, minutes)| minutes }
      end

      content_tag(:figure, class: "es-time-allocation") do
        safe_join([
          content_tag(:figcaption, "Scheduled day · #{@starts_at}–#{@ends_at} · #{total} minutes"),
          content_tag(:div, class: "es-time-allocation__bar", "aria-hidden": true) do
            safe_join(positive.map do |key, label, minutes|
              tag.span(style: "flex-grow: #{minutes}", data: { category: key }, title: "#{label}: #{minutes} minutes")
            end)
          end,
          content_tag(:dl, class: "es-time-allocation__legend") do
            safe_join(positive.map do |key, label, minutes|
              content_tag(:div, data: { category: key }) do
                safe_join([content_tag(:dt, label), content_tag(:dd, "#{minutes} min")])
              end
            end)
          end
        ])
      end
    end
  end
end
