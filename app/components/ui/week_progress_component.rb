# frozen_string_literal: true

module Ui
  # Compact weekday coverage for adaptive School week setup.
  # Display order is Monday-first for Ghana / most school calendars; stored weekday numbers stay Sunday=0.
  class WeekProgressComponent < ApplicationComponent
    DISPLAY_ORDER = [1, 2, 3, 4, 5, 6, 0].freeze
    SHORT_LABELS = {
      0 => "Sun",
      1 => "Mon",
      2 => "Tue",
      3 => "Wed",
      4 => "Thu",
      5 => "Fri",
      6 => "Sat"
    }.freeze

    def initialize(progress:, **html)
      @progress = progress
      @html = html
    end

    def call
      labels = @progress[:labels] || Scheduling::AdaptiveFlow::WEEKDAY_LABELS
      configured = Array(@progress[:operating]).map(&:to_i)
      content_tag(:div, class: token_list("es-week-progress", @html.delete(:class)), role: "list", "aria-label": "School week progress", **@html) do
        safe_join(DISPLAY_ORDER.map do |day|
          state = day_state(day, configured)
          content_tag(:div, class: "es-week-progress__day es-week-progress__day--#{state}", role: "listitem", "aria-label": "#{labels[day]}: #{state_label(state)}") do
            safe_join([
              tag.span(class: "es-week-progress__dot", "aria-hidden": true),
              content_tag(:span, SHORT_LABELS.fetch(day), class: "es-week-progress__abbr"),
              content_tag(:span, state_label(state), class: "es-week-progress__status")
            ])
          end
        end)
      end
    end

    private

    def day_state(day, operating)
      return :pending if operating.empty?
      return :not_school unless operating.include?(day)
      return :ready if Array(@progress[:covered]).map(&:to_i).include?(day)
      return :current if Array(@progress[:current_group]).map(&:to_i).include?(day)

      :outstanding
    end

    def state_label(state)
      {
        pending: "—",
        ready: "Ready",
        current: "Now",
        outstanding: "Next",
        not_school: "Off"
      }.fetch(state)
    end
  end
end
