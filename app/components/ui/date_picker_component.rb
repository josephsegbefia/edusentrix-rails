# frozen_string_literal: true

module Ui
  class DatePickerComponent < ApplicationComponent
    include Ui::PickerFieldHelpers

    def initialize(
      name:,
      id: nil,
      label: nil,
      value: nil,
      min: nil,
      max: nil,
      disabled_dates: [],
      week_starts_on: 1,
      locale: nil,
      clearable: true,
      required: false,
      error: nil,
      hint: nil,
      disabled: false,
      input_type: :text,
      **html
    )
      @name = name
      @id = picker_field_id(name, id)
      @label = label
      @value = value
      @min = min
      @max = max
      @disabled_dates = Array(disabled_dates)
      @week_starts_on = week_starts_on
      @locale = locale
      @clearable = clearable
      @required = required
      @error = error
      @hint = hint
      @disabled = disabled
      @input_type = input_type.to_sym
      @html = html
    end

    def call
      picker_field_wrapper(error: @error) do
        safe_join([
          picker_chrome(label: @label, field_id: @id, hint: @hint, error: @error, required: @required),
          content_tag(
            :div,
            class: token_list("es-datepicker", @html.delete(:class)),
            data: {
              controller: "date-picker",
              date_picker_week_starts_on_value: @week_starts_on,
              date_picker_min_value: @min,
              date_picker_max_value: @max,
              date_picker_disabled_dates_value: @disabled_dates,
              date_picker_clearable_value: @clearable,
              date_picker_locale_value: @locale,
              action: "keydown@window->date-picker#closeOnEscape"
            }
          ) do
            safe_join([
              tag.div(class: "es-datepicker__input-row") do
                safe_join([
                  form_input,
                  calendar_toggle_button,
                  (@clearable ? clear_button : nil)
                ].compact)
              end,
              calendar_panel
            ])
          end
        ])
      end
    end

    private

    def picker_field_wrapper(error:, &block)
      content_tag(:div, class: token_list("es-field", { "is-invalid" => error.present? }), &block)
    end

    def form_input
      common = {
        id: @id,
        disabled: @disabled,
        required: @required,
        autocomplete: "off",
        placeholder: "YYYY-MM-DD",
        inputmode: "numeric",
        class: "es-input es-datepicker__input",
        "aria-invalid": (@error.present? || nil),
        "aria-describedby": picker_described_by(@id, @hint, @error),
        "data-date-picker-target": "input",
        "data-action": "input->date-picker#onInputChange blur->date-picker#onInputBlur"
      }
      if @input_type == :hidden
        safe_join([
          tag.input(type: :hidden, name: @name, value: @value, data: { date_picker_target: "hidden" }),
          tag.input(type: :text, value: @value, **common, name: nil)
        ])
      else
        tag.input(type: :text, name: @name, value: @value, **common)
      end
    end

    def calendar_toggle_button
      render(
        Ui::IconButtonComponent.new(
          icon: "calendar",
          label: "Open calendar",
          type: :button,
          disabled: @disabled,
          class: "es-datepicker__toggle",
          data: { date_picker_target: "trigger", action: "click->date-picker#toggle" }
        )
      )
    end

    def clear_button
      render(
        Ui::IconButtonComponent.new(
          icon: "x",
          label: "Clear date",
          type: :button,
          disabled: @disabled,
          class: "es-datepicker__clear",
          data: { action: "click->date-picker#clear" }
        )
      )
    end

    def calendar_panel
      tag.div(
        class: "es-datepicker__calendar es-popover es-calendar",
        hidden: true,
        role: "dialog",
        "aria-modal": "false",
        "aria-label": "Choose date",
        data: { date_picker_target: "panel" }
      ) do
        tag.div("", data: { date_picker_target: "calendar" })
      end
    end
  end
end