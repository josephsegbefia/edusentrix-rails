# frozen_string_literal: true

require "test_helper"

class Ui::DialogComponentTest < ViewComponent::TestCase
  test "renders closed dialog with title and stimulus controller" do
    render_inline(
      Ui::DialogComponent.new(title: "Edit profile", description: "Update your details", id: "profile-dialog")
    ) do
      "Form body"
    end

    assert_selector "[data-controller='dialog']"
    assert_selector "[data-dialog-open-value='false']"
    assert_selector "[role='dialog'][aria-modal='true']#profile-dialog[hidden]", visible: :all
    assert_selector ".es-backdrop[hidden]", visible: :all
    assert_selector "h2.es-dialog__title#profile-dialog-title", text: "Edit profile", visible: :all
    assert_selector ".es-dialog__description", text: "Update your details", visible: :all
    assert_selector ".es-dialog__body", text: "Form body", visible: :all
    assert_selector ".es-dialog--md", visible: :all
  end

  test "renders open dialog for SSR demo" do
    render_inline(
      Ui::DialogComponent.new(title: "Preview", open: true, size: :lg, id: "preview-dialog")
    )

    assert_selector "[data-dialog-open-value='true']"
    assert_selector "#preview-dialog.es-dialog--lg:not([hidden])"
    assert_selector ".es-backdrop:not([hidden])"
  end

  test "supports xl size for setup wizards" do
    render_inline(
      Ui::DialogComponent.new(title: "Configure", size: :xl, id: "xl-dialog")
    )

    assert_selector "#xl-dialog.es-dialog--xl", visible: :all
  end

  test "renders optional footer slot" do
    render_inline(Ui::DialogComponent.new(title: "Save", id: "save-dialog")) do |dialog|
      dialog.with_footer { "<button type='button'>Save</button>".html_safe }
      "Content"
    end

    assert_selector ".es-dialog__footer button", text: "Save", visible: :all
  end

  test "confirm dialog focuses cancel when destructive" do
    render_inline(
      Ui::ConfirmDialogComponent.new(
        title: "Delete item",
        message: "This cannot be undone.",
        destructive: true,
        id: "delete-dialog"
      )
    )

    assert_selector "[data-dialog-target='cancel'][data-es-autofocus]", visible: :all
    assert_no_selector "[data-dialog-target='confirm'][data-es-autofocus]", visible: :all
    assert_selector ".es-btn--danger", text: "Confirm", visible: :all
  end
end