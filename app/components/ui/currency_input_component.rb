# frozen_string_literal: true

module Ui
  class CurrencyInputComponent < ApplicationComponent
    CURRENCY_SYMBOLS = {
      "GHS" => "₵",
      "JPY" => "¥",
      "KWD" => "د.ك",
      "USD" => "$",
      "GBP" => "£",
      "EUR" => "€"
    }.freeze

    def initialize(
      name:,
      currency: "GHS",
      id: nil,
      label: nil,
      hint: nil,
      error: nil,
      value: nil,
      fraction_digits: nil,
      locale: nil,
      disabled: false,
      required: false,
      **html
    )
      @name = name
      @currency = currency.to_s.upcase
      @id = id || name.to_s.gsub(/[\[\]]+/, "_").gsub(/_+\z/, "")
      @label = label
      @hint = hint
      @error = error
      @value = value
      @fraction_digits = fraction_digits.nil? ? MoneyContract.fraction_digits(@currency) : fraction_digits.to_i
      @locale = locale
      @disabled = disabled
      @required = required
      @html = html
    end

    def call
      content_tag(:div, class: token_list("es-field", { "is-invalid" => @error.present? }, @html.delete(:class))) do
        safe_join([
          (@label ? render(Ui::LabelComponent.new(text: @label, for_id: "#{@id}-display", required: @required)) : nil),
          currency_root,
          (@hint ? render(Ui::FieldHintComponent.new(text: @hint, id: "#{@id}-hint")) : nil),
          render(Ui::FieldErrorComponent.new(text: @error, id: "#{@id}-error"))
        ].compact)
      end
    end

    private

    def currency_root
      content_tag(
        :div,
        class: "es-currency",
        data: {
          controller: "currency-input",
          currency_input_currency_value: @currency,
          currency_input_fraction_digits_value: @fraction_digits,
          currency_input_locale_value: @locale,
          action: "input->currency-input#onInput blur->currency-input#onBlur"
        }.compact
      ) do
        safe_join([
          content_tag(:span, currency_symbol, class: "es-currency__symbol", "aria-hidden": true),
          tag.input(
            type: "text",
            inputmode: @fraction_digits.zero? ? "numeric" : "decimal",
            id: "#{@id}-display",
            class: token_list("es-input", "es-currency__amount"),
            disabled: @disabled,
            required: @required,
            autocomplete: "off",
            placeholder: display_placeholder,
            "aria-invalid": (@error.present? || nil),
            "aria-describedby": described_by,
            data: { currency_input_target: "display" }
          ),
          tag.input(
            type: "hidden",
            name: @name,
            id: @id,
            value: @value,
            data: { currency_input_target: "hidden" }
          )
        ])
      end
    end

    def currency_symbol
      CURRENCY_SYMBOLS.fetch(@currency, @currency)
    end

    def display_placeholder
      @fraction_digits.zero? ? "0" : "0.#{"0" * @fraction_digits}"
    end

    def described_by
      ids = []
      ids << "#{@id}-hint" if @hint
      ids << "#{@id}-error" if @error.present?
      ids.join(" ").presence
    end
  end
end