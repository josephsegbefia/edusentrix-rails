# frozen_string_literal: true

module Ui
  class ConfirmDialogComponent < ApplicationComponent
    renders_one :trigger

    def initialize(
      title:,
      message:,
      confirm_label: "Confirm",
      cancel_label: "Cancel",
      destructive: false,
      open: false,
      id: nil,
      dismissible: true,
      **html
    )
      @title = title
      @message = message
      @confirm_label = confirm_label
      @cancel_label = cancel_label
      @destructive = destructive
      @open = open
      @id = id
      @dismissible = dismissible
      @html = html
    end

    def call
      render(
        Ui::DialogComponent.new(
          title: @title,
          size: :sm,
          dismissible: @dismissible,
          open: @open,
          id: @id,
          **@html
        )
      ) do |dialog|
        dialog.with_trigger { trigger } if trigger?
        dialog.with_footer { footer_actions }
        content_tag(:p, @message, class: "es-dialog__description")
      end
    end

    private

    def footer_actions
      safe_join([
        render(
          Ui::ButtonComponent.new(
            label: @cancel_label,
            variant: :secondary,
            data: {
              dialog_target: "cancel",
              action: "click->dialog#close",
              es_autofocus: (@destructive ? "" : nil)
            }.compact
          )
        ),
        render(
          Ui::ButtonComponent.new(
            label: @confirm_label,
            variant: (@destructive ? :danger : :primary),
            data: {
              dialog_target: "confirm",
              action: "click->dialog#guardConfirm",
              es_autofocus: (@destructive ? nil : "")
            }.compact
          )
        )
      ])
    end
  end
end
