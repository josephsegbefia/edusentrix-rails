# frozen_string_literal: true
module Ui
  class BreadcrumbsComponent < ApplicationComponent
    def initialize(items:, **html)
      @items = items
      @html = html
    end
    def call
      content_tag(:nav, class: token_list("es-breadcrumbs", @html.delete(:class)), "aria-label": "Breadcrumb", **@html) do
        content_tag(:ol) do
          safe_join(@items.each_with_index.map { |item, idx|
            last = idx == @items.length - 1
            content_tag(:li) do
              if last || item[:href].blank?
                content_tag(:span, item[:label], "aria-current": (last ? "page" : nil))
              else
                link_to(item[:label], item[:href], class: "es-link")
              end
            end
          })
        end
      end
    end
  end
end
