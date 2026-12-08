# frozen_string_literal: true

require "test_helper"

class Ui::ButtonComponentTest < ViewComponent::TestCase
  test "renders primary button label" do
    render_inline(Ui::ButtonComponent.new(label: "Save changes", variant: :primary))
    assert_selector "button.es-btn.es-btn--primary", text: "Save changes"
  end

  test "renders disabled state" do
    render_inline(Ui::ButtonComponent.new(label: "Nope", disabled: true))
    assert_selector "button[disabled]"
  end

  test "renders link variant when href provided" do
    render_inline(Ui::ButtonComponent.new(label: "Open", href: "/design-studio"))
    assert_selector "a.es-btn[href='/design-studio']", text: "Open"
  end
end
