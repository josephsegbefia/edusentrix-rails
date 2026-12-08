# frozen_string_literal: true
module Ui
  class StatCardComponent < ApplicationComponent
    def initialize(label:, value:, hint: nil, **html)
      @label = label
      @value = value
      @hint = hint
      @html = html
    end
    def call
      content_tag(:div, class: token_list("es-stat", @html.delete(:class)), **@html) do
        safe_join([
          content_tag(:p, @label, class: "es-stat__label"),
          content_tag(:p, @value, class: "es-stat__value es-tabular"),
          (@hint ? content_tag(:p, @hint, class: "es-stat__hint") : nil)
        ].compact)
      end
    end
  end
end
