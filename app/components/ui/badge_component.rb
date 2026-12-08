# frozen_string_literal: true
module Ui
  class BadgeComponent < ApplicationComponent
    def initialize(text:, tone: :neutral, **html)
      @text = text
      @tone = tone.to_sym
      @html = html
    end
    def call
      content_tag(:span, @text, class: token_list("es-badge", "es-badge--#{@tone}", @html.delete(:class)), **@html)
    end
  end
end
