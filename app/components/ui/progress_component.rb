# frozen_string_literal: true

module Ui
  class ProgressComponent < ApplicationComponent
    def initialize(value:, label: nil, detail: nil, max: 100, **html)
      @value = value.to_f
      @label = label
      @detail = detail
      @max = max.to_f
      @html = html
    end
    def percent
      ((@value / @max) * 100).clamp(0, 100).round
    end
    def call
      content_tag(:div, class: token_list("es-progress", @html.delete(:class)), **@html) do
        safe_join([
          content_tag(:div, class: "es-progress__meta") do
            safe_join([
              content_tag(:span, @detail || @label || "Progress"),
              content_tag(:span, "#{percent}%", class: "es-tabular")
            ])
          end,
          content_tag(:div, class: "es-progress__track", role: "progressbar", "aria-valuemin": 0, "aria-valuemax": @max.to_i, "aria-valuenow": @value.to_i, "aria-label": @label || "Progress") do
            content_tag(:div, nil, class: "es-progress__bar", style: "width: #{percent}%")
          end
        ])
      end
    end
  end
end
