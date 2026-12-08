# frozen_string_literal: true
module Ui
  class PageHeaderComponent < ApplicationComponent
    def initialize(title:, description: nil, **html)
      @title = title
      @description = description
      @html = html
    end
    def call
      content_tag(:header, class: token_list("es-page-header", @html.delete(:class)), **@html) do
        safe_join([
          content_tag(:div) do
            safe_join([
              content_tag(:h1, @title, class: "es-page-header__title"),
              (@description ? content_tag(:p, @description, class: "es-page-header__desc") : nil)
            ].compact)
          end,
          (content.present? ? content_tag(:div, content, class: "es-page-header__actions") : nil)
        ].compact)
      end
    end
  end
end
