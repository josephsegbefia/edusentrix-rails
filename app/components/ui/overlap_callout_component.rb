# frozen_string_literal: true

module Ui
  # Visual comparison for overlapping activities (not colour-alone).
  class OverlapCalloutComponent < ApplicationComponent
    def initialize(left:, right:, message: nil, **html)
      @left = left.symbolize_keys
      @right = right.symbolize_keys
      @message = message
      @html = html
    end

    def call
      overlap = overlap_minutes
      content_tag(:aside, class: token_list("es-overlap-callout", @html.delete(:class)), role: "status", **@html) do
        safe_join([
          content_tag(:p, @message.presence || default_message(overlap), class: "es-overlap-callout__message"),
          content_tag(:div, class: "es-overlap-callout__bars", "aria-hidden": true) do
            safe_join([
              bar(@left, "left"),
              bar(@right, "right")
            ])
          end,
          content_tag(:p, "Overlap: #{overlap} minutes (#{overlap_start}–#{overlap_end})", class: "es-overlap-callout__meta")
        ])
      end
    end

    private

    def default_message(overlap)
      "#{@left[:label]} and #{@right[:label]} overlap by #{overlap} minutes."
    end

    def bar(row, side)
      content_tag(:div, class: "es-overlap-callout__bar es-overlap-callout__bar--#{side}") do
        safe_join([
          content_tag(:span, row[:label], class: "es-overlap-callout__label"),
          content_tag(:span, "#{row[:starts_at_local]}–#{row[:ends_at_local]}", class: "es-overlap-callout__times")
        ])
      end
    end

    def overlap_start
      [ @left[:starts_at_local], @right[:starts_at_local] ].max
    end

    def overlap_end
      [ @left[:ends_at_local], @right[:ends_at_local] ].min
    end

    def overlap_minutes
      Scheduling::TimeMath.duration_minutes(overlap_start, overlap_end)
    rescue ArgumentError
      0
    end
  end
end
