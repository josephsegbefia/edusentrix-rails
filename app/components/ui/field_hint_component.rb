# frozen_string_literal: true

module Ui
  class FieldHintComponent < ApplicationComponent
    def initialize(text:, **html)
      @text = text
      @html = html
    end

    def call
      content_tag(:p, @text, class: token_list("es-field-hint", @html.delete(:class)), **@html)
    end
  end
end
