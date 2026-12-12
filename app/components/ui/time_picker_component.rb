# frozen_string_literal: true

module Ui
  # Premium time field — mirrors DatePicker trigger + centered modal pattern.
  # Form value is always 24h HH:MM via a hidden input.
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
      placeholder: nil,
      **html
    )
      @name = name
      @id = picker_field_id(name, id)
      @label = label
      @value = normalize_value(value)
      @step = step.to_i.positive? ? step.to_i : 5
      @hour12 = hour12
      @min = min
      @max = max
      @clearable = clearable
      @required = required
      @error = error
      @hint = hint
      @disabled = disabled
      @placeholder = placeholder.presence || (@hour12 ? "Select time" : "Select time")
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
              time_picker_clearable_value: @clearable,
              time_picker_placeholder_value: @placeholder,
              action: "keydown@window->time-picker#closeOnEscape"
            }
          ) do
            safe_join([
              tag.input(
                type: :hidden,
                name: @name,
                id: @id,
                value: @value,
                disabled: @disabled,
                required: @required,
                data: { time_picker_target: "hidden" },
                "aria-invalid": (@error.present? || nil),
                "aria-describedby": picker_described_by(@id, @hint, @error)
              ),
              trigger_row,
              backdrop,
              panel
            ])
          end
        ])
      end
    end

    private

    def trigger_row
      tag.div(class: "es-timepicker__input-row") do
        safe_join([
          content_tag(
            :button,
            type: :button,
            class: token_list("es-timepicker__trigger", { "is-empty" => @value.blank?, "is-disabled" => @disabled }),
            disabled: @disabled,
            id: "#{@id}_trigger",
            "aria-haspopup": "dialog",
            "aria-expanded": "false",
            "aria-label": @label.presence || @placeholder,
            data: {
              time_picker_target: "trigger",
              action: "click->time-picker#toggle keydown->time-picker#onTriggerKeydown"
            }
          ) do
            safe_join([
              content_tag(:span, render(Ui::IconComponent.new(name: "clock", size: :sm)), class: "es-timepicker__trigger-icon", "aria-hidden": true),
              content_tag(:span, display_label, class: "es-timepicker__display", data: { time_picker_target: "display" })
            ])
          end,
          clear_button(hidden: !(@clearable && @value.present? && !@disabled))
        ])
      end
    end

    def clear_button(hidden: false)
      content_tag(
        :button,
        type: :button,
        class: token_list("es-timepicker__clear", { "is-hidden" => hidden }),
        "aria-label": "Clear time",
        hidden: hidden,
        disabled: @disabled,
        data: {
          time_picker_target: "clear",
          action: "click->time-picker#clear"
        }
      ) do
        render(Ui::IconComponent.new(name: "x", size: :sm))
      end
    end

    def backdrop
      tag.div(
        class: "es-timepicker__backdrop",
        hidden: true,
        data: {
          time_picker_target: "backdrop",
          action: "click->time-picker#close"
        }
      )
    end

    def panel
      tag.div(
        class: "es-timepicker__panel es-timepicker__panel--modal",
        hidden: true,
        role: "dialog",
        "aria-modal": "true",
        "aria-label": "Choose time",
        data: { time_picker_target: "panel" }
      ) do
        safe_join([
          tag.div(class: "es-timepicker__panel-header") do
            content_tag(:p, "Choose a time", class: "es-timepicker__panel-title")
          end,
          tag.div(class: "es-timepicker__columns", data: { time_picker_target: "columns" }),
          tag.div(class: "es-timepicker__footer") do
            safe_join([
              tag.button("Now", type: "button", class: "es-btn es-btn--ghost es-btn--sm", data: { action: "click->time-picker#now" }),
              tag.button("Done", type: "button", class: "es-btn es-btn--primary es-btn--sm", data: { action: "click->time-picker#close" })
            ])
          end
        ])
      end
    end

    def display_label
      return @placeholder if @value.blank?

      h, m = @value.to_s.split(":").map(&:to_i)
      return @placeholder unless h && m

      if @hour12
        period = h >= 12 ? "PM" : "AM"
        hour = h % 12
        hour = 12 if hour.zero?
        "#{hour}:#{'%02d' % m} #{period}"
      else
        @value
      end
    end

    def normalize_value(value)
      return nil if value.blank?

      str = value.to_s.strip
      return str if str.match?(/\A\d{2}:\d{2}\z/)

      nil
    end
  end
end
