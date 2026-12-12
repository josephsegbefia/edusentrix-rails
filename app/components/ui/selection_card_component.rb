# frozen_string_literal: true

module Ui
  # Premium selectable card used for single (radio) or multiple (checkbox) choice surfaces.
  class SelectionCardComponent < ApplicationComponent
    ACCENTS = {
      violet: "violet",
      indigo: "indigo",
      teal: "teal",
      amber: "amber",
      rose: "rose",
      sky: "sky",
      emerald: "emerald"
    }.freeze

    LAYOUTS = %i[horizontal stacked].freeze

    def initialize(
      name:,
      value:,
      title:,
      description: nil,
      icon: nil,
      accent: :violet,
      mode: :single,
      layout: :horizontal,
      checked: false,
      disabled: false,
      id: nil,
      required: false,
      **html
    )
      @name = name
      @value = value
      @title = title
      @description = description
      @icon = icon
      @accent = ACCENTS.fetch(accent.to_sym) { "violet" }
      @mode = mode.to_sym
      @layout = LAYOUTS.include?(layout.to_sym) ? layout.to_sym : :horizontal
      @checked = checked
      @disabled = disabled
      @id = id || "#{name.to_s.gsub(/[\[\]]+/, "_")}_#{value}"
      @required = required
      @html = html
    end

    def call
      content_tag(
        :label,
        class: token_list(
          "es-selection-card",
          "es-selection-card--#{@accent}",
          "es-selection-card--#{@layout}",
          {
            "is-selected" => @checked,
            "is-disabled" => @disabled
          },
          @html.delete(:class)
        ),
        for: @id
      ) do
        safe_join([
          tag.input(
            type: input_type,
            name: @name,
            id: @id,
            value: @value,
            checked: @checked,
            disabled: @disabled,
            required: (@required && @mode == :single) || nil,
            class: "es-selection-card__input",
            data: { selection_group_target: "input" }.merge(@html.delete(:data) || {}),
            **@html
          ),
          content_tag(:span, class: "es-selection-card__body") { body_content }
        ])
      end
    end

    private

    def input_type
      @mode == :multiple ? "checkbox" : "radio"
    end

    def body_content
      if @layout == :stacked
        safe_join([
          content_tag(:span, class: "es-selection-card__header") do
            safe_join([
              icon_node,
              indicator_node
            ].compact)
          end,
          copy_node
        ])
      else
        safe_join([
          icon_node,
          copy_node,
          indicator_node
        ].compact)
      end
    end

    def icon_node
      return unless @icon

      content_tag(:span, render(Ui::IconComponent.new(name: @icon, size: :md)), class: "es-selection-card__icon", "aria-hidden": true)
    end

    def copy_node
      content_tag(:span, class: "es-selection-card__copy") do
        safe_join([
          content_tag(:span, @title, class: "es-selection-card__title"),
          (@description.present? ? content_tag(:span, @description, class: "es-selection-card__desc") : nil)
        ].compact)
      end
    end

    def indicator_node
      content_tag(:span, class: "es-selection-card__indicator", "aria-hidden": true) do
        render(Ui::IconComponent.new(name: "check", size: :sm))
      end
    end
  end
end
