# frozen_string_literal: true

module Ui
  class TextFieldComponent < ApplicationComponent
    def initialize(name:, id: nil, label: nil, value: nil, type: "text", placeholder: nil, hint: nil, error: nil, disabled: false, required: false, **html)
      @name = name
      @id = id || name.to_s.gsub(/[\[\]]+/, "_").gsub(/_+\z/, "")
      @label = label
      @value = value
      @type = type
      @placeholder = placeholder
      @hint = hint
      @error = error
      @disabled = disabled
      @required = required
      @html = html
    end

    def call
      content_tag(:div, class: token_list("es-field", { "is-invalid" => @error.present? })) do
        safe_join([
          (@label ? render(Ui::LabelComponent.new(text: @label, for_id: @id, required: @required)) : nil),
          tag.input(
            type: @type,
            name: @name,
            id: @id,
            value: @value,
            placeholder: @placeholder,
            disabled: @disabled,
            required: @required,
            class: token_list("es-input", @html.delete(:class)),
            "aria-invalid": (@error.present? || nil),
            "aria-describedby": described_by,
            **@html
          ),
          (@hint ? render(Ui::FieldHintComponent.new(text: @hint, id: "#{@id}-hint")) : nil),
          render(Ui::FieldErrorComponent.new(text: @error, id: "#{@id}-error"))
        ].compact)
      end
    end

    def described_by
      ids = []
      ids << "#{@id}-hint" if @hint
      ids << "#{@id}-error" if @error.present?
      ids.join(" ").presence
    end
  end
end
