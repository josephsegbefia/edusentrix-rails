# frozen_string_literal: true

module Ui
  class EmptyStateComponent < ApplicationComponent
    def initialize(title:, description: nil, icon: "box", compact: false, illustration: nil, **html)
      @title = title
      @description = description
      @icon = icon
      @compact = compact
      @illustration = illustration
      @html = html
    end
    def call
      content_tag(:div, class: token_list("es-empty", { "es-empty--compact" => @compact, "es-empty--illustrated" => @illustration.present? }, @html.delete(:class)), **@html) do
        safe_join([
          (@illustration ? helpers.image_tag(@illustration, alt: "", class: "es-empty__illustration") : content_tag(:div, render(Ui::IconComponent.new(name: @icon, size: :xl)), class: "es-empty__icon", "aria-hidden": true)),
          content_tag(:h3, @title, class: "es-empty__title"),
          (@description ? content_tag(:p, @description, class: "es-empty__desc") : nil),
          (content.present? ? content_tag(:div, content, class: "es-empty__actions") : nil)
        ].compact)
      end
    end
  end
end
