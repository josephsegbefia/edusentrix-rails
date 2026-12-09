# frozen_string_literal: true

module Ui
  class ButtonComponent < ApplicationComponent
    VARIANTS = %i[primary secondary soft ghost danger].freeze
    SIZES = %i[sm md lg].freeze

    def initialize(label: nil, variant: :primary, size: :md, type: :button, href: nil, disabled: false, loading: false, full_width: false, **html)
      @label = label
      @variant = variant.to_sym
      @size = size.to_sym
      @type = type
      @href = href
      @disabled = disabled
      @loading = loading
      @full_width = full_width
      @html = html
    end

    def call
      # Prefer the native :disabled attribute for real <button> elements.
      # Emitting a sticky .is-disabled class here desyncs when Stimulus/JS
      # toggles the disabled property without also toggling the class
      # (pale primary that still submits). Keep .is-disabled only for
      # non-interactive link stand-ins, which cannot use :disabled.
      disabled_now = @disabled || @loading
      classes = token_list(
        "es-btn",
        "es-btn--#{@variant}",
        "es-btn--#{@size}",
        {
          "es-btn--full" => @full_width,
          "is-loading" => @loading,
          "is-disabled" => disabled_now && @href.present?
        },
        @html.delete(:class)
      )
      body = safe_join([
        (@loading ? render(Ui::SpinnerComponent.new(size: :sm, label: "Loading")) : nil),
        content.presence || @label
      ].compact, " ")

      if @href.present? && !disabled_now
        link_to(body, @href, class: classes, **@html)
      else
        content_tag(
          :button,
          body,
          type: @type,
          class: classes,
          disabled: disabled_now,
          "aria-busy": (@loading || nil),
          "aria-disabled": (disabled_now || nil),
          **@html
        )
      end
    end
  end
end
