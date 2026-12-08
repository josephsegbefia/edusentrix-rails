# frozen_string_literal: true

module Ui
  class PhoneInputComponent < ApplicationComponent
    COUNTRY_OPTIONS = [
      { iso2: "GH", name: "Ghana", dial: "233" },
      { iso2: "NG", name: "Nigeria", dial: "234" },
      { iso2: "KE", name: "Kenya", dial: "254" },
      { iso2: "ZA", name: "South Africa", dial: "27" },
      { iso2: "EG", name: "Egypt", dial: "20" },
      { iso2: "US", name: "United States", dial: "1" },
      { iso2: "CA", name: "Canada", dial: "1" },
      { iso2: "GB", name: "United Kingdom", dial: "44" },
      { iso2: "IE", name: "Ireland", dial: "353" },
      { iso2: "FR", name: "France", dial: "33" },
      { iso2: "DE", name: "Germany", dial: "49" },
      { iso2: "NL", name: "Netherlands", dial: "31" },
      { iso2: "BE", name: "Belgium", dial: "32" },
      { iso2: "ES", name: "Spain", dial: "34" },
      { iso2: "IT", name: "Italy", dial: "39" },
      { iso2: "PT", name: "Portugal", dial: "351" },
      { iso2: "IN", name: "India", dial: "91" },
      { iso2: "PK", name: "Pakistan", dial: "92" },
      { iso2: "AE", name: "United Arab Emirates", dial: "971" },
      { iso2: "SA", name: "Saudi Arabia", dial: "966" },
      { iso2: "CN", name: "China", dial: "86" },
      { iso2: "JP", name: "Japan", dial: "81" },
      { iso2: "AU", name: "Australia", dial: "61" },
      { iso2: "NZ", name: "New Zealand", dial: "64" },
      { iso2: "BR", name: "Brazil", dial: "55" },
      { iso2: "MX", name: "Mexico", dial: "52" }
    ].freeze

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
          content_tag(:div, class: "es-phone__country") { country_dropdown },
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

    def country_dropdown
      render(Ui::SelectComponent.new(
        name: "country_code",
        id: "#{@id}-country",
        options: country_select_options,
        value: @country,
        placeholder: "Country",
        searchable: true,
        clearable: false,
        required: @required,
        disabled: @disabled,
        variant: :compact,
        bare: true,
        match_width: false,
        native_html: {
          data: {
            phone_input_target: "country"
          }
        }
      ))
    end

    def country_select_options
      COUNTRY_OPTIONS.map do |country|
        {
          value: country[:iso2],
          label: country[:name],
          trigger_label: "+#{country[:dial]}",
          description: "+#{country[:dial]}"
        }
      end
    end

    def national_input
      tag.input(
        type: "tel",
        inputmode: "tel",
        autocomplete: "tel-national",
        id: "#{@id}-national",
        name: "phone_national",
        class: token_list("es-input", "es-phone__national"),
        value: @national,
        disabled: @disabled,
        required: @required,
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
