# frozen_string_literal: true

module Ui
  class MonthPickerComponent < ApplicationComponent
    include Ui::PickerFieldHelpers

    def initialize(
      name:,
      id: nil,
      label: nil,
      value: nil,
      min: nil,
      max: nil,
      locale: nil,
      clearable: true,
      required: false,
      error: nil,
      hint: nil,
      disabled: false,
      **html
    )
      @name = name
      @id = picker_field_id(name, id)
      @label = label
      @value = value
      @min = min
      @max = max
      @locale = locale
      @clearable = clearable
      @required = required
      @error = error
      @hint = hint
      @disabled = disabled
      @html = html
    end

    def call
      content_tag(:div, class: token_list("es-field", { "is-invalid" => @error.present? })) do
        safe_join([
          picker_chrome(label: @label, field_id: @id, hint: @hint, error: @error, required: @required),
          content_tag(
            :div,
            class: token_list("es-datepicker", "es-monthpicker", @html.delete(:class)),
            data: {
              controller: "month-picker",
              month_picker_min_value: @min,
              month_picker_max_value: @max,
              month_picker_clearable_value: @clearable,
              month_picker_locale_value: @locale
            }
          ) do
            safe_join([
              tag.div(class: "es-datepicker__input-row") do
                safe_join([
                  tag.input(
                    type: :text,
                    name: @name,
                    id: @id,
                    value: @value,
                    disabled: @disabled,
                    required: @required,
                    autocomplete: "off",
                    placeholder: "YYYY-MM",
                    class: "es-input es-datepicker__input",
                    "aria-invalid": (@error.present? || nil),
                    "aria-describedby": picker_described_by(@id, @hint, @error),
                    data: { month_picker_target: "input", action: "blur->month-picker#onInputBlur" }
                  ),
                  render(
                    Ui::IconButtonComponent.new(
                      icon: "calendar",
                      label: "Open month picker",
                      type: :button,
                      disabled: @disabled,
                      class: "es-datepicker__toggle",
                      data: { month_picker_target: "trigger", action: "click->month-picker#toggle" }
                    )
                  ),
                  (@clearable ? render(
                    Ui::IconButtonComponent.new(
                      icon: "x",
                      label: "Clear month",
                      type: :button,
                      disabled: @disabled,
                      class: "es-datepicker__clear",
                      data: { action: "click->month-picker#clear" }
                    )
                  ) : nil)
                ].compact)
              end,
              tag.div(
                class: "es-datepicker__calendar es-popover es-calendar es-monthpicker__panel",
                hidden: true,
                role: "dialog",
                "aria-label": "Choose month",
                data: { month_picker_target: "panel" }
              ) do
                tag.div("", data: { month_picker_target: "grid" })
              end
            ])
          end
        ])
      end
    end
  end
end