# frozen_string_literal: true
module Ui
  class TabsComponent < ApplicationComponent
    def initialize(tabs:, selected: nil, **html)
      @tabs = tabs
      @selected = selected || tabs.first&.dig(:id)
      @html = html
    end
    def call
      content_tag(:div, class: token_list("es-tabs", @html.delete(:class)), data: { controller: "tabs" }, **@html) do
        safe_join([
          content_tag(:div, class: "es-tabs__list", role: "tablist") do
            safe_join(@tabs.map { |tab|
              selected = tab[:id].to_s == @selected.to_s
              content_tag(:button, tab[:label], type: "button", class: token_list("es-tabs__tab", { "is-active" => selected }), role: "tab", id: "tab-#{tab[:id]}", "aria-selected": selected, "aria-controls": "panel-#{tab[:id]}", data: { tabs_target: "tab", action: "tabs#select", tabs_id_param: tab[:id] })
            })
          end,
          content_tag(:div, class: "es-tabs__panels") do
            safe_join(@tabs.map { |tab|
              selected = tab[:id].to_s == @selected.to_s
              content_tag(:div, tab[:content], class: token_list("es-tabs__panel", { "is-active" => selected }), role: "tabpanel", id: "panel-#{tab[:id]}", "aria-labelledby": "tab-#{tab[:id]}", hidden: (!selected || nil), data: { tabs_target: "panel", tabs_id_param: tab[:id] })
            })
          end
        ])
      end
    end
  end
end
