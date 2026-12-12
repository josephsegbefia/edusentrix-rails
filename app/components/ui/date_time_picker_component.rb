# frozen_string_literal: true

module Ui
  class DateTimePickerComponent < ApplicationComponent
    include Ui::PickerFieldHelpers

    def initialize(
      name: nil,
      name_date: nil,
      name_time: nil,
      name_iso: nil,
      id: nil,
      label: nil,
      value_date: nil,
      value_time: nil,
      time_zone: nil,
      submit_iso: false,
      week_starts_on: 1,
      locale: nil,
      step: 5,
      hour12: false,
      clearable: true,
      required: false,
      error: nil,
      hint: nil,
      disabled: false,
      **html
    )
      @base_name = name
      @name_date = name_date || (name ? "#{name}[date]" : "date")
      @name_time = name_time || (name ? "#{name}[time]" : "time")
      @name_iso = name_iso || (name ? "#{name}[at]" : "occurred_at")
      @id = picker_field_id(@name_date, id)
      @label = label
      @value_date = value_date
      @value_time = value_time
      @time_zone = time_zone
      @submit_iso = submit_iso || time_zone.present?
      @week_starts_on = week_starts_on
      @locale = locale
      @step = step
      @hour12 = hour12
      @clearable = clearable
      @required = required
      @error = error
      @hint = hint
      @disabled = disabled
      @html = html
    end

    def call
      content_tag(:div, class: token_list("es-field", "es-datetimepicker", { "is-invalid" => @error.present? })) do
        safe_join([
          picker_chrome(label: @label, field_id: @id, hint: @hint, error: @error, required: @required),
          content_tag(
            :div,
            class: token_list(@html.delete(:class)),
            data: {
              controller: "date-time-picker",
              date_time_picker_week_starts_on_value: @week_starts_on,
              date_time_picker_step_value: @step,
              date_time_picker_hour12_value: @hour12,
              date_time_picker_submit_iso_value: @submit_iso,
              date_time_picker_time_zone_value: @time_zone,
              date_time_picker_locale_value: @locale,
              date_time_picker_clearable_value: @clearable,
              time_zone: @time_zone
            }.compact
          ) do
            safe_join([
              tag.div(class: "es-datetimepicker__row") do
                safe_join([
                  date_field,
                  time_field,
                  (@clearable ? clear_button : nil)
                ].compact)
              end,
              iso_field
            ])
          end
        ])
      end
    end

    private

    def date_field
      tag.div(class: "es-datepicker es-datetimepicker__date") do
        safe_join([
          tag.div(class: "es-datepicker__input-row") do
            safe_join([
              tag.input(
                type: :text,
                name: (@submit_iso ? nil : @name_date),
                id: @id,
                value: @value_date,
                disabled: @disabled,
                required: @required,
                autocomplete: "off",
                placeholder: "YYYY-MM-DD",
                class: "es-input es-datepicker__input",
                "aria-invalid": (@error.present? || nil),
                "aria-describedby": picker_described_by(@id, @hint, @error),
                data: { date_time_picker_target: "dateInput", action: "input->date-time-picker#sync" }
              ),
              render(
                Ui::IconButtonComponent.new(
                  icon: "calendar",
                  label: "Open calendar",
                  type: :button,
                  disabled: @disabled,
                  class: "es-datepicker__toggle",
                  data: { date_time_picker_target: "dateTrigger", action: "click->date-time-picker#toggleDate" }
                )
              )
            ])
          end,
          tag.div(
            class: "es-datepicker__calendar es-popover es-calendar",
            hidden: true,
            role: "dialog",
            "aria-label": "Choose date",
            data: { date_time_picker_target: "datePanel" }
          ) do
            tag.div("", data: { date_time_picker_target: "dateCalendar" })
          end
        ])
      end
    end

    def time_field
      tag.div(class: "es-timepicker es-datetimepicker__time") do
        safe_join([
          tag.input(
            type: :hidden,
            name: (@submit_iso ? nil : @name_time),
            id: "#{@id}_time",
            value: @value_time,
            disabled: @disabled,
            required: @required,
            data: { date_time_picker_target: "timeInput", action: "change->date-time-picker#sync" }
          ),
          tag.div(class: "es-timepicker__input-row") do
            content_tag(
              :button,
              type: :button,
              class: token_list("es-timepicker__trigger", { "is-empty" => @value_time.blank?, "is-disabled" => @disabled }),
              disabled: @disabled,
              "aria-haspopup": "dialog",
              "aria-expanded": "false",
              "aria-label": "Choose time",
              data: { date_time_picker_target: "timeTrigger", action: "click->date-time-picker#toggleTime" }
            ) do
              safe_join([
                content_tag(:span, render(Ui::IconComponent.new(name: "clock", size: :sm)), class: "es-timepicker__trigger-icon", "aria-hidden": true),
                content_tag(:span, @value_time.presence || "Select time", class: "es-timepicker__display", data: { date_time_picker_target: "timeDisplay" })
              ])
            end
          end,
          tag.div(
            class: "es-timepicker__backdrop",
            hidden: true,
            data: { date_time_picker_target: "timeBackdrop", action: "click->date-time-picker#closeTime" }
          ),
          tag.div(
            class: "es-timepicker__panel es-timepicker__panel--modal",
            hidden: true,
            role: "dialog",
            "aria-modal": "true",
            "aria-label": "Choose time",
            data: { date_time_picker_target: "timePanel" }
          ) do
            safe_join([
              tag.div(class: "es-timepicker__panel-header") do
                content_tag(:p, "Choose a time", class: "es-timepicker__panel-title")
              end,
              tag.div(class: "es-timepicker__columns", data: { date_time_picker_target: "timeColumns" }),
              tag.div(class: "es-timepicker__footer") do
                tag.button("Done", type: "button", class: "es-btn es-btn--primary es-btn--sm", data: { action: "click->date-time-picker#closeTime" })
              end
            ])
          end
        ])
      end
    end

    def iso_field
      return nil unless @submit_iso

      tag.input(
        type: :hidden,
        name: @name_iso,
        value: nil,
        data: { date_time_picker_target: "isoInput" }
      )
    end

    def clear_button
      render(
        Ui::IconButtonComponent.new(
          icon: "x",
          label: "Clear date and time",
          type: :button,
          disabled: @disabled,
          class: "es-datetimepicker__clear",
          data: { action: "click->date-time-picker#clear" }
        )
      )
    end
  end
end