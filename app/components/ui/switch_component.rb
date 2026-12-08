# frozen_string_literal: true

module Ui
  class SwitchComponent < ApplicationComponent
    def initialize(name:, label:, id: nil, checked: false, disabled: false, **html)
      @name = name
      @label = label
      @id = id || name.to_s
      @checked = checked
      @disabled = disabled
      @html = html
    end

    def call
      content_tag(:label, class: "es-switch-row", for: @id) do
        safe_join([
          content_tag(:span, @label, class: "es-switch-row__label"),
          tag.input(type: "checkbox", role: "switch", name: @name, id: @id, checked: @checked, disabled: @disabled, class: token_list("es-switch", @html.delete(:class)), **@html)
        ])
      end
    end
  end
end
