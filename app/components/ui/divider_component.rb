# frozen_string_literal: true
module Ui
  class DividerComponent < ApplicationComponent
    def initialize(label: nil, **html)
      @label = label
      @html = html
    end
    def call
      if @label.present?
        content_tag(:div, class: token_list("es-divider es-divider--labeled", @html.delete(:class)), role: "separator", **@html) do
          content_tag(:span, @label)
        end
      else
        tag.hr(class: token_list("es-divider", @html.delete(:class)), **@html)
      end
    end
  end
end
