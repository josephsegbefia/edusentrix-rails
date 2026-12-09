# frozen_string_literal: true

require "test_helper"

class Ui::DatePickerComponentTest < ViewComponent::TestCase
  test "renders labeled date picker with stimulus wiring and hidden ISO value" do
    render_inline(
      Ui::DatePickerComponent.new(
        name: "enrollment_date",
        label: "Enrollment date",
        value: "2024-02-29",
        min: "2024-01-01",
        max: "2024-12-31",
        hint: "Civil date only"
      )
    )

    assert_selector "label.es-label", text: "Enrollment date"
    assert_selector "[data-controller='date-picker']"
    assert_selector "input[type='hidden'][name='enrollment_date'][value='2024-02-29']", visible: :all
    assert_selector "button.es-datepicker__trigger[aria-haspopup='dialog']"
    assert_selector "[data-date-picker-target='display']", text: /Feb/
    assert_selector "[data-date-picker-target='panel'].es-datepicker__calendar[hidden]", visible: :all
    assert_selector "[data-date-picker-target='backdrop'].es-datepicker__backdrop[hidden]", visible: :all
    assert_selector ".es-field-hint", text: "Civil date only"
  end

  test "renders validation error state" do
    render_inline(Ui::DatePickerComponent.new(name: "due_on", label: "Due", error: "Required"))
    assert_selector ".es-field-error", text: "Required"
    assert_selector "input[aria-invalid='true']", visible: :all
  end

  test "shows placeholder when empty" do
    render_inline(Ui::DatePickerComponent.new(name: "starts_on", placeholder: "Select date"))
    assert_selector "[data-date-picker-target='display']", text: "Select date"
    assert_selector "button.es-datepicker__trigger.is-empty"
  end
end
