# frozen_string_literal: true

module Ui
  class TabsComponent < ApplicationComponent
    def initialize(tabs:, selected: nil, label: "Sections", id: nil, variant: :default, **html)
      @tabs = tabs
      @selected = selected || tabs.first&.dig(:id)
      @label = label
      @id = id
      @variant = variant.to_sym
      raise ArgumentError, "Invalid tabs variant" unless %i[default workspace].include?(@variant)
      @html = html
    end
    def call
      content_tag(:div, class: token_list("es-tabs", "es-tabs--#{@variant}", @html.delete(:class)), data: { controller: "tabs" }, **@html) do
        safe_join([
          content_tag(:div, class: "es-tabs__list", role: "tablist", "aria-label": @label, data: { action: "keydown->tabs#navigate" }) do
            safe_join(@tabs.map { |tab|
              selected = tab[:id].to_s == @selected.to_s
              content_tag(:button, type: "button", class: token_list("es-tabs__tab", { "is-active" => selected }), role: "tab", id: tab_id(tab), tabindex: (selected ? 0 : -1), "aria-selected": selected, "aria-controls": panel_id(tab), data: { tabs_target: "tab", action: "tabs#select", tabs_id_param: tab[:id] }) do
                safe_join([
                  (render(Ui::IconComponent.new(name: tab[:icon], size: :sm)) if tab[:icon]),
                  content_tag(:span, tab[:label])
                ].compact)
              end
            })
          end,
          content_tag(:div, class: "es-tabs__panels") do
            safe_join(@tabs.map { |tab|
              selected = tab[:id].to_s == @selected.to_s
              content_tag(:div, tab[:content], class: token_list("es-tabs__panel", { "is-active" => selected }), role: "tabpanel", id: panel_id(tab), "aria-labelledby": tab_id(tab), tabindex: 0, hidden: (!selected || nil), data: { tabs_target: "panel", tabs_id_param: tab[:id] })
            })
          end
        ])
      end
    end

    private

    def tab_id(tab)
      [ @id, "tab", tab[:id] ].compact.join("-")
    end

    def panel_id(tab)
      [ @id, "panel", tab[:id] ].compact.join("-")
    end
  end
end
