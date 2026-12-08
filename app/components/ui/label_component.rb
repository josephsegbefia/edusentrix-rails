# frozen_string_literal: true

module Ui
  class LabelComponent < ApplicationComponent
    def initialize(text:, for_id: nil, required: false, **html)
      @text = text
      @for_id = for_id
      @required = required
      @html = html
    end

    def call
      content_tag(:label, class: token_list("es-label", @html.delete(:class)), for: @for_id, **@html) do
        safe_join([
          @text,
          (@required ? content_tag(:span, " *", class: "es-label__req", "aria-hidden": true) : nil)
        ].compact)
      end
    end
  end
end
