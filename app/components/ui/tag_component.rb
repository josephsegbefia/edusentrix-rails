# frozen_string_literal: true
module Ui
  class TagComponent < ApplicationComponent
    def initialize(text:, **html)
      @text = text
      @html = html
    end
    def call
      content_tag(:span, @text, class: token_list("es-tag", @html.delete(:class)), **@html)
    end
  end
end
