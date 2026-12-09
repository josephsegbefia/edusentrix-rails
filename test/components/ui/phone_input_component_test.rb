# frozen_string_literal: true

require "test_helper"

class Ui::PhoneInputComponentTest < ViewComponent::TestCase
  test "renders phone field with stimulus controller and hidden canonical input" do
    render_inline(Ui::PhoneInputComponent.new(name: "guardian_phone", label: "Guardian phone", country: "GH"))

    assert_selector "[data-controller='phone-input']"
    assert_selector ".es-phone__country select[data-phone-input-target='country'], .es-phone__country select[data-select-target='native']", visible: :all
    assert_selector "input.es-phone__national[data-phone-input-target='national']"
    assert_selector "input[type='hidden'][name='guardian_phone'][data-phone-input-target='hidden']", visible: :all
    assert_selector "label.es-label", text: "Guardian phone"
  end
end