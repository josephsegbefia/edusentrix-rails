# frozen_string_literal: true

module Ui
  class PhoneInputComponent < ApplicationComponent
    def initialize(
      name:,
      id: nil,
      label: nil,
      hint: nil,
      error: nil,
      country: "GH",
      national: nil,
      value: nil,
      disabled: false,
      required: false,
      **html
    )
      @name = name
      @id = id || name.to_s.gsub(/[\[\]]+/, "_").gsub(/_+\z/, "")
      @label = label
      @hint = hint
      @error = error
      @country = country.to_s.upcase
      @national = national
      @value = value
      @disabled = disabled
      @required = required
      @html = html
    end

    def call
      content_tag(:div, class: token_list("es-field", { "is-invalid" => @error.present? }, @html.delete(:class))) do
        safe_join([
          (@label ? render(Ui::LabelComponent.new(text: @label, for_id: "#{@id}-national", required: @required)) : nil),
          phone_root,
          (@hint ? render(Ui::FieldHintComponent.new(text: @hint, id: "#{@id}-hint")) : nil),
          render(Ui::FieldErrorComponent.new(text: @error, id: "#{@id}-error"))
        ].compact)
      end
    end

    private

    def phone_root
      content_tag(:div, class: "es-phone", data: phone_stimulus) do
        safe_join([
          country_select,
          national_input,
          tag.input(
            type: "hidden",
            name: @name,
            id: @id,
            value: @value,
            data: { phone_input_target: "hidden" }
          ),
          content_tag(:span, "", class: "es-sr-only es-phone__example", data: { phone_input_target: "hint" })
        ])
      end
    end

    def phone_stimulus
      {
        controller: "phone-input",
        phone_input_default_country_value: @country,
        action: "change->phone-input#sync input->phone-input#sync"
      }
    end

    def country_select
      tag.select(
        class: token_list("es-input", "es-phone__country"),
        id: "#{@id}-country",
        disabled: @disabled,
        required: @required,
        "aria-invalid": (@error.present? || nil),
        "aria-describedby": described_by,
        data: { phone_input_target: "country", action: "change->phone-input#sync" }
      ) do
        tag.option("…", value: @country)
      end
    end

    def national_input
      tag.input(
        type: "tel",
        inputmode: "tel",
        autocomplete: "tel-national",
        id: "#{@id}-national",
        class: token_list("es-input", "es-phone__national"),
        value: @national,
        disabled: @disabled,
        placeholder: "Phone number",
        "aria-invalid": (@error.present? || nil),
        "aria-describedby": described_by,
        data: { phone_input_target: "national", action: "input->phone-input#sync" }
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