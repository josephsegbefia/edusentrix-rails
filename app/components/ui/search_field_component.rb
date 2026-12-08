# frozen_string_literal: true

module Ui
  class SearchFieldComponent < ApplicationComponent
    def initialize(name: "q", placeholder: "Search…", value: nil, label: "Search", **html)
      @name = name
      @placeholder = placeholder
      @value = value
      @label = label
      @html = html
    end

    def call
      content_tag(:div, class: "es-search", role: "search") do
        safe_join([
          content_tag(:span, render(Ui::IconComponent.new(name: "search", size: :sm)), class: "es-search__icon", "aria-hidden": true),
          tag.input(type: "search", name: @name, value: @value, placeholder: @placeholder, class: token_list("es-input es-search__input", @html.delete(:class)), "aria-label": @label, **@html)
        ])
      end
    end
  end
end
