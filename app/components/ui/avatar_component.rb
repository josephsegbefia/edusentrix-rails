# frozen_string_literal: true
module Ui
  class AvatarComponent < ApplicationComponent
    def initialize(name:, src: nil, size: :md, **html)
      @name = name
      @src = src
      @size = size.to_sym
      @html = html
    end
    def initials
      @name.to_s.split.map { |p| p[0] }.first(2).join.upcase
    end
    def call
      classes = token_list("es-avatar", "es-avatar--#{@size}", @html.delete(:class))
      if @src.present?
        tag.img(src: @src, alt: @name, class: classes, **@html)
      else
        content_tag(:span, initials, class: classes, role: "img", "aria-label": @name, **@html)
      end
    end
  end
end
