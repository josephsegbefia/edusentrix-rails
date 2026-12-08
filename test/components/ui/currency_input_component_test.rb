# frozen_string_literal: true

require "test_helper"

class Ui::CurrencyInputComponentTest < ViewComponent::TestCase
  test "renders currency input with fraction digits from contract" do
    render_inline(Ui::CurrencyInputComponent.new(name: "amount", label: "Amount", currency: "GHS", value: "12.50"))

    assert_selector "[data-controller='currency-input']"
    assert_selector "[data-currency-input-fraction-digits-value='2']"
    assert_selector "input[type='hidden'][name='amount'][value='12.50']", visible: :all
    assert_selector ".es-currency__symbol", text: "₵"
  end

  test "uses zero fraction digits for JPY" do
    render_inline(Ui::CurrencyInputComponent.new(name: "fare", currency: "JPY"))

    assert_selector "[data-currency-input-fraction-digits-value='0']"
    assert_selector ".es-currency__symbol", text: "¥"
  end
end