# frozen_string_literal: true

module Ui
  # A preview for a solution, record or resource. Meta must not contain links/buttons
  # when the whole card has a destination.
  class ResourceCardComponent < ApplicationComponent
    include Ui::CardStyleHelpers

    renders_one :meta

    def initialize(title:, description: nil, icon: "box", href: nil, tone: :violet, pattern: nil, **html)
      @title = title
      @description = description
      @icon = icon
      @href = href
      @tone = tone
      @pattern = pattern || Ui::CardStyleHelpers::DEFAULT_PATTERNS.fetch(tone.to_sym, :dots)
      @html = html
    end

    def call
      content
      content_tag(@href.present? ? :a : :article, href: @href, class: token_list("es-card", "es-resource-card", card_style_classes(@tone, @pattern), { "es-card--interactive" => @href.present? }, @html.delete(:class)), **@html) do
        safe_join([
          content_tag(:div, class: "es-resource-card__cover") do
            safe_join([
              render(Ui::IconBadgeComponent.new(icon: @icon)),
              (@href.present? ? render(Ui::IconComponent.new(name: "chevron-right", size: :sm, class: "es-card__arrow")) : nil)
            ].compact)
          end,
          content_tag(:div, class: "es-resource-card__copy") do
            safe_join([
              content_tag(:h3, @title, class: "es-resource-card__title"),
              (content_tag(:p, @description, class: "es-resource-card__description") if @description),
              (content_tag(:div, meta, class: "es-resource-card__meta") if meta?)
            ].compact)
          end
        ].compact)
      end
    end
  end
end
