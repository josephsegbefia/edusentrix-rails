# frozen_string_literal: true

require "test_helper"

class Ui::TooltipComponentTest < ViewComponent::TestCase
  test "renders tooltip with trigger and aria" do
    render_inline(Ui::TooltipComponent.new(text: "More info", id: "tip-more")) do
      '<button type="button">Details</button>'.html_safe
    end

    assert_selector "[data-controller='tooltip']"
    assert_selector "[role='tooltip']#tip-more.es-tooltip[hidden]", text: "More info", visible: :all
    assert_selector ".es-tooltip-root__anchor[aria-describedby='tip-more']"
    assert_selector "button", text: "Details"
    assert_selector "[data-tooltip-text-value='More info']"
  end

  test "documents supplementary-only contract in source" do
    source = File.read(Rails.root.join("app/components/ui/tooltip_component.rb"))
    assert_includes source, "essential"
    assert_includes source, "tooltip"
  end
end