# frozen_string_literal: true

require "test_helper"

class Ui::ButtonComponentTest < ViewComponent::TestCase
  test "renders primary button label" do
    render_inline(Ui::ButtonComponent.new(label: "Save changes", variant: :primary))
    assert_selector "button.es-btn.es-btn--primary", text: "Save changes"
  end

  test "renders disabled state via native attribute without sticky is-disabled class" do
    render_inline(Ui::ButtonComponent.new(label: "Nope", disabled: true))
    assert_selector "button[disabled][aria-disabled]"
    assert_no_selector "button.is-disabled"
  end

  test "enabled primary button is not visually disabled" do
    render_inline(Ui::ButtonComponent.new(label: "Create school workspace", variant: :primary, type: :submit))
    assert_selector "button.es-btn.es-btn--primary:not([disabled]):not(.is-disabled)", text: "Create school workspace"
  end

  test "renders link variant when href provided" do
    render_inline(Ui::ButtonComponent.new(label: "Open", href: "/design-studio"))
    assert_selector "a.es-btn[href='/design-studio']", text: "Open"
  end
end
