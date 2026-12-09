# frozen_string_literal: true

module Ui
  class BackLinkComponent < ApplicationComponent
    def initialize(href:, label:, **html)
      @href = href
      @label = label
      @html = html
    end

    def call
      link_to(
        @href,
        class: token_list("es-back-link", @html.delete(:class)),
        **@html
      ) do
        safe_join([
          render(Ui::IconComponent.new(name: "chevron-left", size: :sm)),
          content_tag(:span, @label)
        ])
      end
    end
  end
end
