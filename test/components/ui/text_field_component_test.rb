# frozen_string_literal: true

require "test_helper"

class Ui::TextFieldComponentTest < ViewComponent::TestCase
  test "renders labeled input" do
    render_inline(Ui::TextFieldComponent.new(name: "school", label: "School", placeholder: "Name"))
    assert_selector "label.es-label", text: "School"
    assert_selector "input.es-input[name='school']"
  end

  test "renders validation error" do
    render_inline(Ui::TextFieldComponent.new(name: "email", label: "Email", error: "Required"))
    assert_selector ".es-field-error", text: "Required"
    assert_selector "input[aria-invalid='true']"
  end
end
