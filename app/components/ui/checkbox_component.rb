# frozen_string_literal: true

module Ui
  class CheckboxComponent < ApplicationComponent
    def initialize(name:, label:, id: nil, checked: false, disabled: false, **html)
      @name = name
      @label = label
      @id = id || name.to_s
      @checked = checked
      @disabled = disabled
      @html = html
    end

    def call
      content_tag(:label, class: "es-check", for: @id) do
        safe_join([
          tag.input(type: "checkbox", name: @name, id: @id, checked: @checked, disabled: @disabled, class: token_list("es-checkbox", @html.delete(:class)), **@html),
          content_tag(:span, @label, class: "es-check__label")
        ])
      end
    end
  end
end
