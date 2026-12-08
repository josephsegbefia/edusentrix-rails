# frozen_string_literal: true

require "test_helper"

class Ui::OtpInputComponentTest < ViewComponent::TestCase
  test "renders otp cells and hidden combined value" do
    render_inline(Ui::OtpInputComponent.new(name: "otp", label: "Verification code", length: 6))

    assert_selector "[data-controller='otp-input']"
    assert_selector "input.es-otp__cell[data-otp-input-target='cell']", count: 6
    assert_selector "input[type='hidden'][name='otp'][data-otp-input-target='hidden']", visible: :all
    assert_selector "input[autocomplete='one-time-code']"
  end
end