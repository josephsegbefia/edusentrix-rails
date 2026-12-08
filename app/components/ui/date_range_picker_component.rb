# frozen_string_literal: true

module Ui
  class DateRangePickerComponent < ApplicationComponent
    include Ui::PickerFieldHelpers

    def initialize(
      name_start: nil,
      name_end: nil,
      name: nil,
      id: nil,
      label: nil,
      value_start: nil,
      value_end: nil,
      min: nil,
      max: nil,
      max_range_days: nil,
      week_starts_on: 1,
      locale: nil,
      clearable: true,
      apply_mode: false,
      required: false,
      error: nil,
      hint: nil,
      disabled: false,
      **html
    )
      @name_start = name_start || (name ? "#{name}[start]" : "start_date")
      @name_end = name_end || (name ? "#{name}[end]" : "end_date")
      @id = picker_field_id(@name_start, id)
      @label = label
      @value_start = value_start
      @value_end = value_end
      @min = min
      @max = max
      @max_range_days = max_range_days
      @week_starts_on = week_starts_on
      @locale = locale
      @clearable = clearable
      @apply_mode = apply_mode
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
            class: token_list("es-datepicker", "es-daterange", @html.delete(:class)),
            data: {
              controller: "date-range-picker",
              date_range_picker_week_starts_on_value: @week_starts_on,
              date_range_picker_min_value: @min,
              date_range_picker_max_value: @max,
              date_range_picker_max_range_days_value: @max_range_days,
              date_range_picker_clearable_value: @clearable,
              date_range_picker_apply_mode_value: @apply_mode,
              date_range_picker_locale_value: @locale,
              action: "keydown@window->date-range-picker#closeOnEscape"
            }
          ) do
            safe_join([
              tag.div(class: "es-datepicker__input-row") do
                safe_join([
                  range_display_input,
                  hidden_inputs,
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

    def range_display_input
      display_value = [@value_start, @value_end].compact.join(" – ")
      tag.input(
        type: :text,
        id: @id,
        value: display_value.presence,
        readonly: true,
        disabled: @disabled,
        required: @required,
        class: "es-input es-datepicker__input es-daterange__display",
        placeholder: "YYYY-MM-DD – YYYY-MM-DD",
        "aria-invalid": (@error.present? || nil),
        "aria-describedby": picker_described_by(@id, @hint, @error),
        data: { date_range_picker_target: "display" }
      )
    end

    def hidden_inputs
      safe_join([
        tag.input(
          type: :hidden,
          name: @name_start,
          value: @value_start,
          data: { date_range_picker_target: "startInput" }
        ),
        tag.input(
          type: :hidden,
          name: @name_end,
          value: @value_end,
          data: { date_range_picker_target: "endInput" }
        )
      ])
    end

    def calendar_toggle_button
      render(
        Ui::IconButtonComponent.new(
          icon: "calendar",
          label: "Open date range calendar",
          type: :button,
          disabled: @disabled,
          class: "es-datepicker__toggle",
          data: { date_range_picker_target: "trigger", action: "click->date-range-picker#toggle" }
        )
      )
    end

    def clear_button
      render(
        Ui::IconButtonComponent.new(
          icon: "x",
          label: "Clear date range",
          type: :button,
          disabled: @disabled,
          class: "es-datepicker__clear",
          data: { action: "click->date-range-picker#clear" }
        )
      )
    end

    def calendar_panel
      tag.div(
        class: "es-datepicker__calendar es-popover es-calendar",
        hidden: true,
        role: "dialog",
        "aria-label": "Choose date range",
        data: { date_range_picker_target: "panel" }
      ) do
        tag.div("", data: { date_range_picker_target: "calendar" })
      end
    end
  end
end