# frozen_string_literal: true
module Ui
  class SectionHeaderComponent < ApplicationComponent
    def initialize(title:, description: nil, **html)
      @title = title
      @description = description
      @html = html
    end
    def call
      content_tag(:div, class: token_list("es-section-header", @html.delete(:class)), **@html) do
        safe_join([
          content_tag(:h2, @title, class: "es-section-header__title"),
          (@description ? content_tag(:p, @description, class: "es-section-header__desc") : nil),
          (content.present? ? content_tag(:div, content, class: "es-section-header__actions") : nil)
        ].compact)
      end
    end
  end
end
