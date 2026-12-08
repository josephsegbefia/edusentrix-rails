# frozen_string_literal: true

module Ui
  class TextareaComponent < ApplicationComponent
    def initialize(name:, id: nil, label: nil, value: nil, placeholder: nil, hint: nil, error: nil, rows: 4, disabled: false, required: false, **html)
      @name = name
      @id = id || name.to_s
      @label = label
      @value = value
      @placeholder = placeholder
      @hint = hint
      @error = error
      @rows = rows
      @disabled = disabled
      @required = required
      @html = html
    end

    def call
      content_tag(:div, class: "es-field") do
        safe_join([
          (@label ? render(Ui::LabelComponent.new(text: @label, for_id: @id, required: @required)) : nil),
          content_tag(:textarea, @value, name: @name, id: @id, rows: @rows, placeholder: @placeholder, disabled: @disabled, required: @required, class: token_list("es-input es-textarea", @html.delete(:class)), "aria-invalid": (@error.present? || nil), **@html),
          (@hint ? render(Ui::FieldHintComponent.new(text: @hint)) : nil),
          render(Ui::FieldErrorComponent.new(text: @error))
        ].compact)
      end
    end
  end
end
