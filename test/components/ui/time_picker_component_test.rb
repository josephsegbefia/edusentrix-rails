# frozen_string_literal: true

require "test_helper"

class Ui::TimePickerComponentTest < ViewComponent::TestCase
  test "renders labeled time picker with stimulus wiring and hidden HH:MM value" do
    render_inline(
      Ui::TimePickerComponent.new(
        name: "teaching_starts_at",
        label: "Lessons begin",
        value: "08:00",
        step: 5,
        hint: "School day start"
      )
    )

    assert_selector "label.es-label", text: "Lessons begin"
    assert_selector "[data-controller='time-picker']"
    assert_selector "input[type='hidden'][name='teaching_starts_at'][value='08:00']", visible: :all
    assert_selector "button.es-timepicker__trigger[aria-haspopup='dialog']"
    assert_selector "[data-time-picker-target='display']", text: "08:00"
    assert_selector "[data-time-picker-target='panel'].es-timepicker__panel--modal[hidden]", visible: :all
    assert_selector "[data-time-picker-target='backdrop'].es-timepicker__backdrop[hidden]", visible: :all
    assert_selector ".es-field-hint", text: "School day start"
  end

  test "renders validation error state" do
    render_inline(Ui::TimePickerComponent.new(name: "ends_at", label: "Ends", error: "Required"))
    assert_selector ".es-field-error", text: "Required"
    assert_selector "input[aria-invalid='true']", visible: :all
  end

  test "shows placeholder when empty" do
    render_inline(Ui::TimePickerComponent.new(name: "starts_at", placeholder: "Select time"))
    assert_selector "[data-time-picker-target='display']", text: "Select time"
    assert_selector "button.es-timepicker__trigger.is-empty"
  end

  test "formats twelve-hour display labels" do
    render_inline(Ui::TimePickerComponent.new(name: "period_start", value: "14:30", hour12: true))
    assert_selector "[data-time-picker-target='display']", text: "2:30 PM"
    assert_selector "input[type='hidden'][value='14:30']", visible: :all
  end
end
