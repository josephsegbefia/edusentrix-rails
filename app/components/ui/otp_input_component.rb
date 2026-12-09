# frozen_string_literal: true

module Ui
  class OtpInputComponent < ApplicationComponent
    def initialize(
      name:,
      length: 6,
      id: nil,
      label: nil,
      hint: nil,
      error: nil,
      value: nil,
      disabled: false,
      required: false,
      **html
    )
      @name = name
      @length = length.to_i.clamp(4, 8)
      @id = id || name.to_s.gsub(/[\[\]]+/, "_").gsub(/_+\z/, "")
      @label = label
      @hint = hint
      @error = error
      @value = value.to_s
      @disabled = disabled
      @required = required
      @html = html
    end

    def call
      content_tag(:div, class: token_list("es-field", { "is-invalid" => @error.present? }, @html.delete(:class))) do
        safe_join([
          (@label ? render(Ui::LabelComponent.new(text: @label, for_id: "#{@id}-cell-0", required: @required)) : nil),
          otp_root,
          (@hint ? render(Ui::FieldHintComponent.new(text: @hint, id: "#{@id}-hint")) : nil),
          render(Ui::FieldErrorComponent.new(text: @error, id: "#{@id}-error"))
        ].compact)
      end
    end

    private

    def otp_root
      digits = @value.chars
      content_tag(
        :div,
        class: "es-otp",
        data: {
          controller: "otp-input",
          otp_input_length_value: @length,
          action: "paste->otp-input#onPaste"
        }
      ) do
        safe_join([
          content_tag(:div, class: "es-otp__cells", role: "group", "aria-label": (@label || "One-time code")) do
            safe_join((0...@length).map { |idx| otp_cell(idx, digits[idx]) })
          end,
          tag.input(
            type: "hidden",
            name: @name,
            id: @id,
            value: @value.presence,
            data: { otp_input_target: "hidden" }
          )
        ])
      end
    end

    def otp_cell(index, char)
      # Allow full-code paste/autofill into a cell (maxlength: 1 truncates before JS runs).
      # The Stimulus controller keeps each cell to one digit after distribute.
      tag.input(
        type: "text",
        inputmode: "numeric",
        pattern: "[0-9]*",
        maxlength: @length,
        autocomplete: (index.zero? ? "one-time-code" : "off"),
        id: "#{@id}-cell-#{index}",
        class: "es-input es-otp__cell",
        value: char,
        disabled: @disabled,
        required: (@required && index.zero?),
        "aria-invalid": (@error.present? || nil),
        "aria-describedby": described_by,
        data: {
          otp_input_target: "cell",
          action: "input->otp-input#onInput keydown->otp-input#onKeydown"
        }
      )
    end

    def described_by
      ids = []
      ids << "#{@id}-hint" if @hint
      ids << "#{@id}-error" if @error.present?
      ids.join(" ").presence
    end
  end
end