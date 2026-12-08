# frozen_string_literal: true

require "test_helper"

class Ui::SelectComponentTest < ViewComponent::TestCase
  OPTIONS = [
    { value: "gh", label: "Ghana" },
    { value: "ng", label: "Nigeria", disabled: true },
    { value: "ke", label: "Kenya" }
  ].freeze

  test "renders label and native select name" do
    render_inline(
      Ui::SelectComponent.new(
        name: "country",
        label: "Country",
        placeholder: "Choose",
        options: OPTIONS
      )
    )

    assert_selector "label.es-label", text: "Country"
    assert_selector "select[name='country']", visible: :all
    assert_selector "[data-controller='select']"
    assert_selector ".es-select__trigger#country-trigger"
    assert_selector ".es-select__actions .es-select__chevron"
    assert_no_selector ".es-select > .es-select__clear"
    assert_no_selector ".es-select__panel.es-overlay-root", visible: :all
  end

  test "renders options in listbox" do
    render_inline(
      Ui::SelectComponent.new(name: "country", options: OPTIONS)
    )

    assert_selector ".es-select__option", count: 3, visible: :all
    assert_selector ".es-select__option[data-value='gh']", text: /Ghana/, visible: :all
    assert_selector ".es-select__option[data-disabled='true']", text: /Nigeria/, visible: :all
  end

  test "renders multi selected values" do
    render_inline(
      Ui::MultiSelectComponent.new(
        name: "tags",
        options: OPTIONS,
        value: %w[gh ke]
      )
    )

    assert_selector "select[name='tags[]'][multiple]", visible: :all
    assert_selector "option[value='gh'][selected]", visible: :all
    assert_selector "option[value='ke'][selected]", visible: :all
    assert_selector ".es-select__option[aria-selected='true']", count: 2, visible: :all
    assert_selector "[data-select-multiple-value='true']"
  end

  test "marks disabled option in native select" do
    render_inline(
      Ui::SelectComponent.new(name: "country", options: OPTIONS)
    )

    assert_selector "option[value='ng'][disabled]", visible: :all
  end
end