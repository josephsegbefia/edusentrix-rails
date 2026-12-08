# frozen_string_literal: true
module Ui
  class SpinnerComponent < ApplicationComponent
    def initialize(size: :md, label: "Loading", **html)
      @size = size.to_sym
      @label = label
      @html = html
    end
    def call
      content_tag(:span, class: token_list("es-spinner", "es-spinner--#{@size}", @html.delete(:class)), role: "status", **@html) do
        safe_join([
          render(Ui::IconComponent.new(name: "loader", size: @size == :sm ? :sm : :md, decorative: true)),
          content_tag(:span, @label, class: "es-sr-only")
        ])
      end
    end
  end
end
