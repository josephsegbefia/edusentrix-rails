# frozen_string_literal: true

module Ui
  # V2 date field — V1-inspired centered calendar modal (not native type=date).
  # Form value is always ISO YYYY-MM-DD via a hidden input.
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
      week_starts_on: 0,
      locale: nil,
      clearable: true,
      required: false,
      error: nil,
      hint: nil,
      disabled: false,
      placeholder: "Select date",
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
      @placeholder = placeholder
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
              date_picker_placeholder_value: @placeholder,
              action: "keydown@window->date-picker#closeOnEscape"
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
                data: { date_picker_target: "hidden" },
                "aria-invalid": (@error.present? || nil),
                "aria-describedby": picker_described_by(@id, @hint, @error)
              ),
              trigger_button,
              backdrop,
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

    def trigger_button
      tag.div(class: "es-datepicker__input-row") do
        safe_join([
          content_tag(
            :button,
            type: :button,
            class: token_list("es-datepicker__trigger", { "is-empty" => @value.blank?, "is-disabled" => @disabled }),
            disabled: @disabled,
            id: "#{@id}_trigger",
            "aria-haspopup": "dialog",
            "aria-expanded": "false",
            "aria-label": @label.presence || @placeholder,
            data: {
              date_picker_target: "trigger",
              action: "click->date-picker#toggle keydown->date-picker#onTriggerKeydown"
            }
          ) do
            safe_join([
              content_tag(:span, render(Ui::IconComponent.new(name: "calendar", size: :sm)), class: "es-datepicker__trigger-icon", "aria-hidden": true),
              content_tag(:span, display_label, class: "es-datepicker__display", data: { date_picker_target: "display" })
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
        class: token_list("es-datepicker__clear", { "is-hidden" => hidden }),
        "aria-label": "Clear date",
        hidden: hidden,
        disabled: @disabled,
        data: {
          date_picker_target: "clear",
          action: "click->date-picker#clear"
        }
      ) do
        render(Ui::IconComponent.new(name: "x", size: :sm))
      end
    end

    def backdrop
      tag.div(
        class: "es-datepicker__backdrop",
        hidden: true,
        data: {
          date_picker_target: "backdrop",
          custom_date_picker_popover: true,
          action: "click->date-picker#close"
        }
      )
    end

    def calendar_panel
      tag.div(
        class: "es-datepicker__calendar es-datepicker__calendar--modal es-calendar",
        hidden: true,
        role: "dialog",
        "aria-modal": "true",
        "aria-label": "Choose date",
        data: {
          date_picker_target: "panel",
          custom_date_picker_popover: true
        }
      ) do
        tag.div("", data: { date_picker_target: "calendar" })
      end
    end

    def display_label
      return @placeholder if @value.blank?

      date = Date.iso8601(@value.to_s)
      date.strftime("%a, %b #{date.day}, %Y")
    rescue ArgumentError, TypeError
      @placeholder
    end
  end
end
