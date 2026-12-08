# frozen_string_literal: true

module Ui
  class IconButtonComponent < ApplicationComponent
    def initialize(icon:, label:, variant: :ghost, size: :md, type: :button, disabled: false, **html)
      @icon = icon
      @label = label
      @variant = variant
      @size = size
      @type = type
      @disabled = disabled
      @html = html
    end

    def call
      classes = token_list("es-btn", "es-icon-btn", "es-btn--#{@variant}", "es-btn--#{@size}", @html.delete(:class))
      content_tag(:button, type: @type, class: classes, disabled: @disabled, "aria-label": @label, **@html) do
        render(Ui::IconComponent.new(name: @icon, size: @size == :sm ? :sm : :md, decorative: true))
      end
    end
  end
end
