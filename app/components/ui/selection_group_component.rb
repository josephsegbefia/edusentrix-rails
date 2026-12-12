# frozen_string_literal: true

module Ui
  # Accessible group of premium selection cards (single or multiple).
  class SelectionGroupComponent < ApplicationComponent
    def initialize(
      name:,
      options:,
      mode: :single,
      layout: :horizontal,
      legend: nil,
      value: nil,
      values: nil,
      required: false,
      show_count: false,
      columns: 1,
      **html
    )
      @name = name
      @options = Array(options)
      @mode = mode.to_sym
      @layout = layout.to_sym
      @legend = legend
      @value = value
      @values = Array(values).map(&:to_s)
      @required = required
      @show_count = show_count
      @columns = columns.to_i.clamp(1, 4)
      @html = html
    end

    def call
      content_tag(
        :fieldset,
        class: token_list(
          "es-selection-group",
          "es-selection-group--cols-#{@columns}",
          "es-selection-group--layout-#{@layout}",
          @html.delete(:class)
        ),
        data: {
          controller: "selection-group",
          selection_group_mode_value: @mode.to_s,
          selection_group_show_count_value: @show_count
        },
        **@html
      ) do
        safe_join([
          (@legend.present? ? content_tag(:legend, @legend, class: "es-selection-group__legend") : nil),
          (@show_count ? content_tag(:p, count_label, class: "es-selection-group__count", data: { selection_group_target: "count" }) : nil),
          content_tag(:div, class: "es-selection-group__grid", role: "presentation") do
            safe_join(@options.map { |option| card_for(option) })
          end
        ].compact)
      end
    end

    private

    def card_for(option)
      opt = option.deep_symbolize_keys
      checked = if @mode == :multiple
        @values.include?(opt[:value].to_s)
      else
        @value.to_s == opt[:value].to_s
      end

      render(
        Ui::SelectionCardComponent.new(
          name: field_name,
          value: opt[:value],
          title: opt.fetch(:title),
          description: opt[:description],
          icon: opt[:icon],
          accent: opt[:accent] || :violet,
          mode: @mode,
          layout: @layout,
          checked: checked,
          disabled: opt.fetch(:disabled, false),
          required: @required && @mode == :single,
          data: opt[:data].presence || {}
        )
      )
    end

    def field_name
      @mode == :multiple ? "#{@name}[]" : @name
    end

    def count_label
      n = @mode == :multiple ? @values.size : (@value.present? ? 1 : 0)
      "#{n} selected"
    end
  end
end
