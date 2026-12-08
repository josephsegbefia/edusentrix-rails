# frozen_string_literal: true

require "test_helper"

class Ui::IconComponentTest < ViewComponent::TestCase
  test "renders decorative svg" do
    render_inline(Ui::IconComponent.new(name: "search"))
    assert_selector "svg.es-icon[aria-hidden='true']"
  end

  test "raises on unknown icon" do
    assert_raises(ArgumentError) { render_inline(Ui::IconComponent.new(name: "not-real")) }
  end
end
