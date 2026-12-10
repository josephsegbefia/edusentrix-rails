# frozen_string_literal: true

module Ui
  # Shared academic record family: calendar, level, class and subject variants.
  class AcademicCardComponent < ApplicationComponent
    include Ui::CardStyleHelpers
    renders_one :actions

    def initialize(title:, icon:, facts:, href: nil, description: nil, eyebrow: nil, status: nil, tone: :violet, **html)
      @title, @icon, @facts, @href = title, icon, facts, href
      @description, @eyebrow, @status, @tone, @html = description, eyebrow, status, tone, html
    end

    def call
      content
      content_tag(:article, class: token_list("es-card", "es-academic-card", card_style_classes(@tone, Ui::CardStyleHelpers::DEFAULT_PATTERNS.fetch(@tone)), @html.delete(:class)), **@html) do
        safe_join([
          content_tag(:header, class: "es-academic-card__header") do
            safe_join([ render(Ui::IconBadgeComponent.new(icon: @icon)), (@status ? content_tag(:span, @status.humanize, class: token_list("es-badge", %w[active current].include?(@status) ? "es-badge--ok" : "es-badge--muted")) : nil) ].compact)
          end,
          content_tag(:div, class: "es-academic-card__copy") do
            safe_join([
              (content_tag(:p, @eyebrow, class: "es-academic-card__eyebrow") if @eyebrow),
              content_tag(:h3, @href ? link_to(@title, @href) : @title, class: "es-academic-card__title"),
              (content_tag(:p, @description, class: "es-academic-card__description") if @description)
            ].compact)
          end,
          content_tag(:dl, class: "es-academic-card__facts") do
            safe_join(@facts.map { |fact| content_tag(:div) { safe_join([ content_tag(:dt, fact.fetch(:label)), content_tag(:dd, fact.fetch(:value)) ]) } })
          end,
          (content_tag(:footer, actions, class: "es-academic-card__actions") if actions?)
        ].compact)
      end
    end
  end
end
