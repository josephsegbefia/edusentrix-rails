# frozen_string_literal: true
module Ui
  class CardComponent < ApplicationComponent
    def initialize(padding: true, **html)
      @padding = padding
      @html = html
    end
    def call
      content_tag(:div, content, class: token_list("es-card", { "es-card--pad" => @padding }, @html.delete(:class)), **@html)
    end
  end
end
