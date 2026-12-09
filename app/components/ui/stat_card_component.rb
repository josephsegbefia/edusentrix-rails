# frozen_string_literal: true
module Ui
  class StatCardComponent < ApplicationComponent
    def initialize(label:, value:, hint: nil, icon: nil, accent: nil, href: nil, **html)
      @label = label
      @value = value
      @hint = hint
      @icon = icon
      @accent = accent
      @href = href
      @html = html
    end

    def call
      classes = token_list("es-stat-card", @html.delete(:class))
      body = safe_join([
        (@icon.present? ? icon_row : nil),
        content_tag(:div) do
          safe_join([
            content_tag(:div, @value, class: "es-stat-card__value"),
            content_tag(:div, @label, class: "es-stat-card__label"),
            (@hint ? content_tag(:div, @hint, class: "es-stat-card__hint") : nil)
          ].compact)
        end
      ].compact)

      if @href.present?
        link_to(@href, class: classes, **@html) { body }
      else
        content_tag(:div, body, class: classes, **@html)
      end
    end

    private

    def icon_row
      accent_class = @accent.present? ? "es-stat-card__icon--#{@accent}" : "es-stat-card__icon--violet"
      content_tag(:div, class: "es-stat-card__top") do
        content_tag(:span, render(Ui::IconComponent.new(name: @icon, size: :sm)), class: token_list("es-stat-card__icon", accent_class))
      end
    end
  end
end
