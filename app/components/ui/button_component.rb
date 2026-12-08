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
      classes = token_list(
        "es-btn",
        "es-btn--#{@variant}",
        "es-btn--#{@size}",
        { "es-btn--full" => @full_width, "is-loading" => @loading, "is-disabled" => @disabled },
        @html.delete(:class)
      )
      body = safe_join([
        (@loading ? render(Ui::SpinnerComponent.new(size: :sm, label: "Loading")) : nil),
        content.presence || @label
      ].compact, " ")

      if @href.present? && !@disabled
        link_to(body, @href, class: classes, **@html)
      else
        content_tag(:button, body, type: @type, class: classes, disabled: @disabled || @loading, "aria-busy": (@loading || nil), **@html)
      end
    end
  end
end
