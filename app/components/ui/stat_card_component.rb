# frozen_string_literal: true

module Ui
  class StatCardComponent < ApplicationComponent
    include Ui::CardStyleHelpers

    ACCENT_STYLES = { "violet" => [ :violet, :dots ], "blue" => [ :blue, :rings ], "teal" => [ :cyan, :grid ], "amber" => [ :amber, :lines ] }.freeze

    def initialize(label:, value:, hint: nil, icon: nil, accent: nil, href: nil, tone: nil, pattern: nil, **html)
      @label = label
      @value = value
      @hint = hint
      @icon = icon
      preset = ACCENT_STYLES.fetch(accent.to_s, [ :violet, :dots ])
      @tone = tone || preset.first
      @pattern = pattern || (tone ? Ui::CardStyleHelpers::DEFAULT_PATTERNS.fetch(tone.to_sym, :dots) : preset.last)
      @href = href
      @html = html
    end

    def call
      classes = token_list("es-card", "es-metric-card", card_style_classes(@tone, @pattern), { "es-card--interactive" => @href.present? }, @html.delete(:class))
      body = safe_join([
        content_tag(:div, class: "es-metric-card__header") do
          safe_join([
            content_tag(:span, @label, class: "es-metric-card__label"),
            (@icon.present? ? render(Ui::IconBadgeComponent.new(icon: @icon, tone: :neutral)) : nil)
          ].compact)
        end,
        content_tag(:div, @value, class: "es-metric-card__value"),
        content_tag(:div, class: "es-metric-card__footer") do
          safe_join([
            (@hint ? content_tag(:span, @hint, class: "es-metric-card__hint") : nil),
            (@href.present? ? render(Ui::IconComponent.new(name: "chevron-right", size: :sm)) : nil)
          ].compact)
        end
      ].compact)

      if @href.present?
        link_to(@href, class: classes, **@html) { body }
      else
        content_tag(:article, body, class: classes, **@html)
      end
    end
  end
end
