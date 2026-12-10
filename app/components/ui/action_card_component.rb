# frozen_string_literal: true

module Ui
  class ActionCardComponent < ApplicationComponent
    include Ui::CardStyleHelpers

    def initialize(title:, href:, icon:, description: nil, tone: :violet, pattern: nil, **html)
      @title = title
      @href = href
      @icon = icon
      @description = description
      @tone = tone
      @pattern = pattern || Ui::CardStyleHelpers::DEFAULT_PATTERNS.fetch(tone.to_sym, :dots)
      @html = html
      raise ArgumentError, "Action cards require a destination" if @href.blank?
    end

    def call
      link_to(@href, class: token_list("es-card", "es-action-tile", "es-card--interactive", card_style_classes(@tone, @pattern), @html.delete(:class)), **@html) do
        safe_join([
          render(Ui::IconBadgeComponent.new(icon: @icon, size: :sm)),
          content_tag(:span, class: "es-action-tile__copy") do
            safe_join([
              content_tag(:span, @title, class: "es-action-tile__title"),
              (content_tag(:span, @description, class: "es-action-tile__description") if @description)
            ].compact)
          end,
          render(Ui::IconComponent.new(name: "chevron-right", size: :sm, class: "es-card__arrow"))
        ])
      end
    end
  end
end
