# frozen_string_literal: true
module Ui
  class AlertComponent < ApplicationComponent
    ICONS = { success: "check", warning: "alert-triangle", danger: "alert-circle", info: "info", neutral: "info" }.freeze
    def initialize(title: nil, tone: :info, banner: false, **html)
      @title = title
      @tone = tone.to_sym
      @banner = banner
      @html = html
    end
    def call
      content_tag(:div, class: token_list("es-alert", "es-alert--#{@tone}", { "es-alert--banner" => @banner }, @html.delete(:class)), role: "status", **@html) do
        safe_join([
          content_tag(:span, render(Ui::IconComponent.new(name: ICONS.fetch(@tone, "info"), size: :md)), class: "es-alert__icon", "aria-hidden": true),
          content_tag(:div, class: "es-alert__body") do
            safe_join([
              (@title ? content_tag(:p, @title, class: "es-alert__title") : nil),
              content_tag(:div, content, class: "es-alert__text")
            ].compact)
          end
        ])
      end
    end
  end
end
