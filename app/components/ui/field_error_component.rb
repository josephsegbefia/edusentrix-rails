# frozen_string_literal: true

module Ui
  class FieldErrorComponent < ApplicationComponent
    def initialize(text:, **html)
      @text = text
      @html = html
    end

    def call
      return if @text.blank?
      content_tag(:p, @text, class: token_list("es-field-error", @html.delete(:class)), role: "alert", **@html)
    end
  end
end
