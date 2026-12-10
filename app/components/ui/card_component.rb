# frozen_string_literal: true

module Ui
  # Shared surface and header/footer contract. Callers own data and authorization.
  class CardComponent < ApplicationComponent
    VARIANTS = %i[default actions collection].freeze
    renders_one :actions
    renders_one :footer

    def initialize(title: nil, description: nil, icon: nil, padding: true, as: nil, variant: :default, **html)
      @title = title
      @description = description
      @icon = icon
      @padding = padding
      @variant = variant.to_sym
      @as = as || (title.present? ? :section : :div)
      @html = html
      raise ArgumentError, "Invalid card element" unless %i[div section article aside].include?(@as.to_sym)
      raise ArgumentError, "Invalid card variant" unless VARIANTS.include?(@variant)
    end

    def call
      body = content # Resolve slots declared in the caller's block before the header.
      structured = @title.present? || actions? || footer?
      @html[:aria] ||= { label: @title } if @title.present?
      content_tag(@as, class: token_list("es-card", "es-card--#{@variant}", { "es-card--pad" => @padding, "es-card--structured" => structured }, @html.delete(:class)), **@html) do
        if structured
          safe_join([
            header,
            content_tag(:div, body, class: "es-card__body"),
            (content_tag(:footer, footer, class: "es-card__footer") if footer?)
          ].compact)
        else
          body
        end
      end
    end

    private

    def header
      return if @title.blank? && !actions?

      content_tag(:header, class: "es-card__header") do
        safe_join([
          content_tag(:div, class: "es-card__heading") do
            safe_join([
              (render(Ui::IconBadgeComponent.new(icon: @icon, size: :sm)) if @icon),
              content_tag(:div) do
                safe_join([
                  (content_tag(:h2, @title, class: "es-card__title") if @title),
                  (content_tag(:p, @description, class: "es-card__description") if @description.present?)
                ].compact)
              end
            ].compact)
          end,
          (content_tag(:div, actions, class: "es-card__actions") if actions?)
        ].compact)
      end
    end
  end
end
