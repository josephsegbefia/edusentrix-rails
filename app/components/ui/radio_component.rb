# frozen_string_literal: true

module Ui
  class RadioComponent < ApplicationComponent
    def initialize(name:, value:, label:, id: nil, checked: false, disabled: false, **html)
      @name = name
      @value = value
      @label = label
      @id = id || "#{name}_#{value}"
      @checked = checked
      @disabled = disabled
      @html = html
    end

    def call
      content_tag(:label, class: "es-check", for: @id) do
        safe_join([
          tag.input(type: "radio", name: @name, id: @id, value: @value, checked: @checked, disabled: @disabled, class: token_list("es-radio", @html.delete(:class)), **@html),
          content_tag(:span, @label, class: "es-check__label")
        ])
      end
    end
  end
end
