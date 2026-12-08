# frozen_string_literal: true

module Ui
  class LinkComponent < ApplicationComponent
    def initialize(href:, label: nil, muted: false, **html)
      @href = href
      @label = label
      @muted = muted
      @html = html
    end

    def call
      classes = token_list("es-link", { "es-link--muted" => @muted }, @html.delete(:class))
      link_to(content.presence || @label, @href, class: classes, **@html)
    end
  end
end
