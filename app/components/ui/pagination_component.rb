# frozen_string_literal: true

module Ui
  # Database-independent navigation. The caller builds URLs so filters, frames
  # and route conventions stay with the owning directory. Link count is bounded.
  class PaginationComponent < ApplicationComponent
    def initialize(page:, per_page:, total_count:, url:, item_label: "records", label: "Pagination", **html)
      @total_count = [ total_count.to_i, 0 ].max
      @per_page = [ per_page.to_i, 1 ].max
      @total_pages = [ (@total_count + @per_page - 1) / @per_page, 1 ].max
      @page = page.to_i.clamp(1, @total_pages)
      @url = url
      @item_label = item_label
      @label = label
      @html = html
    end

    def call
      content_tag(:nav, class: token_list("es-pagination", @html.delete(:class)), aria: { label: @label }, **@html) do
        safe_join([
          summary,
          content_tag(:div, class: "es-pagination__navigation") do
            safe_join([
              direction(:previous),
              content_tag(:ol, class: "es-pagination__pages") { safe_join(page_items) },
              content_tag(:span, "#{@page} / #{@total_pages}", class: "es-pagination__position", aria: { label: "Page #{@page} of #{@total_pages}" }),
              direction(:next)
            ])
          end
        ])
      end
    end

    private

    def summary
      first = @total_count.zero? ? 0 : (@page - 1) * @per_page + 1
      last = [ @page * @per_page, @total_count ].min
      content_tag(:p, class: "es-pagination__summary") do
        safe_join([
          content_tag(:span, "Showing ", class: "es-pagination__showing"),
          content_tag(:strong, "#{helpers.number_with_delimiter(first)}–#{helpers.number_with_delimiter(last)}"),
          " of ", content_tag(:strong, helpers.number_with_delimiter(@total_count)), " #{@item_label}"
        ])
      end
    end

    def page_items
      start = [ [ @page - 1, 2 ].max, [ @total_pages - 3, 2 ].max ].min
      numbers = [ 1, *(start..[ start + 2, @total_pages - 1 ].min).to_a, @total_pages ].uniq.sort
      previous = nil
      numbers.flat_map do |number|
        items = []
        if previous && number > previous + 1
          items << content_tag(:li, content_tag(:span, "…", aria: { hidden: true }), class: "es-pagination__gap")
        end
        items << content_tag(:li) do
          if number == @page
            content_tag(:span, number, class: "es-pagination__page is-current", aria: { current: "page", label: "Page #{number}" })
          else
            link_to(number, @url.call(number), class: "es-pagination__page", aria: { label: "Go to page #{number}" })
          end
        end
        previous = number
        items
      end
    end

    def direction(kind)
      previous = kind == :previous
      target = @page + (previous ? -1 : 1)
      disabled = target < 1 || target > @total_pages
      text = previous ? "Previous" : "Next"
      icon = render(Ui::IconComponent.new(name: previous ? "chevron-left" : "chevron-right", size: :sm))
      body = safe_join(previous ? [ icon, content_tag(:span, text) ] : [ content_tag(:span, text), icon ])
      classes = "es-pagination__direction"
      if disabled
        content_tag(:span, body, class: "#{classes} is-disabled", aria: { disabled: true, label: "#{text} page" })
      else
        link_to(body, @url.call(target), class: classes, rel: previous ? "prev" : "next", aria: { label: "#{text} page" })
      end
    end
  end
end
