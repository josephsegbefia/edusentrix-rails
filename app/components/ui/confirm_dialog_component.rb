# frozen_string_literal: true

module Ui
  # Compact action confirmation — replaces browser `confirm()` / native Turbo alerts.
  #
  # Turbo forms/links may set:
  #   data-turbo-confirm           → message
  #   data-confirm-title
  #   data-confirm-detail
  #   data-confirm-button
  #   data-confirm-cancel
  #   data-confirm-destructive="true"
  class ConfirmDialogComponent < ApplicationComponent
    renders_one :trigger

    def initialize(
      title:,
      message:,
      detail: nil,
      confirm_label: "Confirm",
      cancel_label: "Cancel",
      destructive: false,
      tone: nil,
      icon: nil,
      open: false,
      id: nil,
      dismissible: true,
      host: false,
      **html
    )
      @title = title
      @message = message
      @detail = detail
      @confirm_label = confirm_label
      @cancel_label = cancel_label
      @destructive = destructive || tone.to_s == "destructive"
      @icon = icon.presence || (@destructive ? "alert-triangle" : "info")
      @open = open
      @id = id
      @dismissible = dismissible
      @host = host
      @html = html
    end

    def call
      render(
        Ui::DialogComponent.new(
          title: @title,
          description: nil,
          icon: @icon,
          icon_tone: (@destructive ? :warning : :brand),
          size: :sm,
          dismissible: @dismissible,
          open: @open,
          id: @id,
          class: token_list(
            "es-confirm-dialog",
            {
              "es-confirm-dialog--destructive" => @destructive,
              "es-confirm-dialog--host" => @host
            },
            @html.delete(:class)
          ),
          data: host_data.merge(normalize_data(@html.delete(:data))),
          **@html
        )
      ) do |dialog|
        dialog.with_trigger { trigger } if trigger?
        dialog.with_footer { footer_actions }
        body_content
      end
    end

    private

    def normalize_data(data)
      return {} if data.blank?

      data.to_h.transform_keys(&:to_sym)
    end

    def host_data
      return {} unless @host

      { controller: "app-confirm" }
    end

    def body_content
      content_tag(:div, class: "es-confirm-dialog__body") do
        safe_join([
          content_tag(
            :p,
            @message,
            class: "es-confirm-dialog__message",
            id: (@id.present? ? "#{@id}-message" : nil),
            data: (@host ? { app_confirm_target: "message" } : nil)
          ),
          content_tag(
            :p,
            @detail.to_s,
            class: "es-confirm-dialog__detail",
            hidden: @detail.blank?,
            data: (@host ? { app_confirm_target: "detail" } : nil)
          )
        ])
      end
    end

    def footer_actions
      safe_join([
        render(
          Ui::ButtonComponent.new(
            label: @cancel_label,
            variant: :secondary,
            data: cancel_button_data
          )
        ),
        render(
          Ui::ButtonComponent.new(
            label: @confirm_label,
            variant: (@destructive ? :danger : :primary),
            data: confirm_button_data
          )
        )
      ])
    end

    def cancel_button_data
      data = {
        dialog_target: "cancel",
        action: "click->dialog#close",
        es_autofocus: (@destructive ? "" : nil)
      }
      if @host
        data[:action] = "click->dialog#close click->app-confirm#cancel"
        data[:app_confirm_target] = "cancelButton"
      end
      data.compact
    end

    def confirm_button_data
      data = {
        dialog_target: "confirm",
        action: "click->dialog#confirmAndClose",
        es_autofocus: (@destructive ? nil : "")
      }
      if @host
        data[:action] = "click->app-confirm#confirm click->dialog#confirmAndClose"
        data[:app_confirm_target] = "confirmButton"
      end
      data.compact
    end
  end
end
