# frozen_string_literal: true

module Ui
  class HeroCardComponent < ApplicationComponent
    renders_one :actions
    renders_one :meta
    renders_one :visual

    def initialize(title:, description:, eyebrow: nil, context: nil, illustration: nil, **html)
      @title = title
      @description = description
      @eyebrow = eyebrow
      @context = context
      @illustration = illustration
      @html = html
    end

    def call
      content
      render Ui::CardComponent.new(padding: false, as: :section, class: token_list("es-hero-card", @html.delete(:class)), aria: { label: @title }, **@html) do
        safe_join([
          content_tag(:div, class: "es-hero-card__copy") do
            safe_join([
              (content_tag(:p, @eyebrow, class: "es-hero-card__eyebrow") if @eyebrow),
              content_tag(:h1, @title, class: "es-hero-card__title"),
              (content_tag(:p, @context, class: "es-hero-card__context") if @context),
              content_tag(:p, @description, class: "es-hero-card__description"),
              (content_tag(:div, meta, class: "es-hero-card__meta") if meta?),
              (content_tag(:div, actions, class: "es-hero-card__actions") if actions?)
            ].compact)
          end,
          (content_tag(:div, visual, class: "es-hero-card__visual") if visual?),
          (helpers.image_tag(@illustration, class: "es-hero-card__art", alt: "") if @illustration && !visual?)
        ].compact)
      end
    end
  end
end
