# frozen_string_literal: true

require "test_helper"

class Ui::SelectionCardComponentTest < ViewComponent::TestCase
  test "renders accessible radio card" do
    render_inline(
      Ui::SelectionCardComponent.new(
        name: "structure",
        value: "independent",
        title: "Independent school",
        description: "One school",
        icon: "school",
        accent: :violet,
        mode: :single,
        checked: true
      )
    )

    assert_selector "label.es-selection-card.is-selected"
    assert_selector "input[type='radio'][name='structure'][value='independent'][checked]"
    assert_text "Independent school"
  end

  test "renders checkbox card for multiple mode" do
    render_inline(
      Ui::SelectionCardComponent.new(
        name: "interests[]",
        value: "finance",
        title: "Finance",
        icon: "wallet",
        accent: :emerald,
        mode: :multiple
      )
    )

    assert_selector "input[type='checkbox'][name='interests[]'][value='finance']"
  end

  test "renders stacked layout with header icon and indicator" do
    render_inline(
      Ui::SelectionCardComponent.new(
        name: "interests[]",
        value: "timetable",
        title: "Timetable",
        description: "Scheduling and conflict management for classes and teachers.",
        icon: "calendar",
        accent: :indigo,
        mode: :multiple,
        layout: :stacked
      )
    )

    assert_selector "label.es-selection-card.es-selection-card--stacked"
    assert_selector ".es-selection-card__header .es-selection-card__icon"
    assert_selector ".es-selection-card__header .es-selection-card__indicator"
    assert_selector ".es-selection-card__copy .es-selection-card__title", text: "Timetable"
    assert_selector ".es-selection-card__copy .es-selection-card__desc"
    assert_selector "label.es-selection-card--horizontal", count: 0
  end

  test "horizontal remains the default layout" do
    render_inline(
      Ui::SelectionCardComponent.new(
        name: "structure",
        value: "independent",
        title: "Independent school",
        icon: "school",
        mode: :single
      )
    )

    assert_selector "label.es-selection-card--horizontal"
  end

  test "checked input is associated for label activation" do
    render_inline(
      Ui::SelectionCardComponent.new(
        name: "value",
        value: "structured",
        title: "Regular periods",
        mode: :single,
        required: true
      )
    )

    assert_selector "label.es-selection-card[for='value_structured']"
    assert_selector "input#value_structured[type='radio'][name='value'][value='structured']"
    assert_selector "input[data-selection-group-target='input']"
  end
end

