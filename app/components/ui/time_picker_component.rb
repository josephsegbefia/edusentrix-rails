# frozen_string_literal: true

module Ui
  class TimePickerComponent < ApplicationComponent
    include Ui::PickerFieldHelpers

    def initialize(
      name:,
      id: nil,
      label: nil,
      value: nil,
      step: 5,
      hour12: false,
      min: nil,
      max: nil,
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
      @step = step
      @hour12 = hour12
      @min = min
      @max = max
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
            class: token_list("es-timepicker", @html.delete(:class)),
            data: {
              controller: "time-picker",
              time_picker_step_value: @step,
              time_picker_hour12_value: @hour12,
              time_picker_min_value: @min,
              time_picker_max_value: @max,
              time_picker_clearable_value: @clearable
            }
          ) do
            safe_join([
              tag.div(class: "es-timepicker__input-row") do
                safe_join([
                  tag.input(
                    type: :text,
                    name: @name,
                    id: @id,
                    value: @value,
                    disabled: @disabled,
                    required: @required,
                    autocomplete: "off",
                    placeholder: @hour12 ? "h:mm AM" : "HH:mm",
                    class: "es-input es-timepicker__input",
                    "aria-invalid": (@error.present? || nil),
                    "aria-describedby": picker_described_by(@id, @hint, @error),
                    data: { time_picker_target: "input", action: "blur->time-picker#onInputBlur" }
                  ),
                  render(
                    Ui::IconButtonComponent.new(
                      icon: "clock",
                      label: "Open time picker",
                      type: :button,
                      disabled: @disabled,
                      class: "es-timepicker__toggle",
                      data: { time_picker_target: "trigger", action: "click->time-picker#toggle" }
                    )
                  ),
                  (@clearable ? render(
                    Ui::IconButtonComponent.new(
                      icon: "x",
                      label: "Clear time",
                      type: :button,
                      disabled: @disabled,
                      class: "es-timepicker__clear",
                      data: { action: "click->time-picker#clear" }
                    )
                  ) : nil)
                ].compact)
              end,
              tag.div(
                class: "es-timepicker__panel es-popover",
                hidden: true,
                role: "dialog",
                "aria-label": "Choose time",
                data: { time_picker_target: "panel" }
              ) do
                safe_join([
                  tag.div(class: "es-timepicker__columns", data: { time_picker_target: "columns" }),
                  tag.div(class: "es-datepicker__footer") do
                    tag.button("Now", type: "button", class: "es-btn es-btn--ghost es-btn--sm", data: { action: "click->time-picker#now" })
                  end
                ])
              end
            ])
          end
        ])
      end
    end
  end
end