# frozen_string_literal: true
module Ui
  class SkeletonComponent < ApplicationComponent
    def initialize(width: "100%", height: "1rem", rounded: true, **html)
      @width = width
      @height = height
      @rounded = rounded
      @html = html
    end
    def call
      content_tag(:span, nil, class: token_list("es-skeleton", { "es-skeleton--pill" => @rounded }, @html.delete(:class)), style: "width: #{@width}; height: #{@height};", "aria-hidden": true, **@html)
    end
  end
end
