# frozen_string_literal: true

module Ui
  class ActionMenuComponent < ApplicationComponent
    def initialize(trigger_label:, items:, id: nil, trigger_icon: "menu", trigger_variant: :soft, icon_only: false, align: :start, disabled: false, **html)
      @trigger_label = trigger_label
      @items = normalize_items(items)
      @id = id || "action-menu-#{@trigger_label.to_s.parameterize}"
      @trigger_icon = trigger_icon
      @trigger_variant = trigger_variant.to_sym
      @icon_only = icon_only
      @align = align.to_sym
      @disabled = disabled
      @html = html
    end

    def call
      content_tag(:div, class: token_list("es-action-menu", @html.delete(:class)), data: { controller: "action-menu" }) do
        safe_join([trigger, menu_panel])
      end
    end

    private

    def trigger
      variant = %i[soft ghost secondary].include?(@trigger_variant) ? @trigger_variant : :soft
      tag.button(
        type: "button",
        id: trigger_id,
        class: token_list(
          "es-btn",
          "es-btn--#{variant}",
          "es-btn--sm",
          { "es-icon-btn" => @icon_only }
        ),
        disabled: @disabled,
        "aria-label": (@icon_only ? @trigger_label : nil),
        "aria-haspopup": "menu",
        "aria-expanded": "false",
        "aria-controls": menu_id,
        data: {
          action_menu_target: "trigger",
          action: "click->action-menu#toggle keydown->action-menu#onTriggerKeydown"
        }
      ) do
        safe_join([
          content_tag(:span, render(Ui::IconComponent.new(name: @trigger_icon, size: :sm)), "aria-hidden": true),
          (@icon_only ? nil : content_tag(:span, @trigger_label))
        ].compact)
      end
    end

    def menu_panel
      content_tag(
        :div,
        id: menu_id,
        class: "es-menu",
        role: "menu",
        hidden: true,
        tabindex: "-1",
        "aria-labelledby": trigger_id,
        data: {
          action_menu_target: "menu",
          action: "keydown->action-menu#onMenuKeydown"
        }
      ) do
        content_tag(:ul, class: "es-menu__list", role: "none", data: { action_menu_target: "list" }) do
          safe_join(@items.map.with_index { |item, idx| menu_item_markup(item, idx) })
        end
      end
    end

    def menu_item_markup(item, idx)
      if item[:separator]
        # Pass explicit content so kwargs are HTML attributes, not tag body text.
        return content_tag(:li, "", role: "separator", class: "es-menu__separator")
      end

      content_tag(:li, role: "none") do
        if item[:href]
          link_to(
            item_body(item),
            item[:href],
            class: "es-menu__item",
            role: "menuitem",
            tabindex: "-1",
            id: "#{@id}-item-#{idx}",
            **item.fetch(:html, {}),
            data: {
              action_menu_target: "item",
              action: "click->action-menu#deferClose"
            }.merge(item.fetch(:data, {}))
          )
        else
          item_data = item.fetch(:data, {}).transform_keys(&:to_sym)
          extra_action = item_data.delete(:action)
          tag.button(
            type: "button",
            class: "es-menu__item",
            role: "menuitem",
            tabindex: "-1",
            id: "#{@id}-item-#{idx}",
            disabled: item[:disabled],
            data: {
              action_menu_target: "item",
              action: [ "click->action-menu#activate", extra_action ].compact.join(" ")
            }.merge(item_data)
          ) do
            item_body(item)
          end
        end
      end
    end

    def item_body(item)
      safe_join([
        (item[:icon] ? render(Ui::IconComponent.new(name: item[:icon], size: :sm)) : nil),
        content_tag(:span, item[:label])
      ].compact)
    end

    def trigger_id
      "#{@id}-trigger"
    end

    def menu_id
      "#{@id}-menu"
    end

    def normalize_items(items)
      items.map do |item|
        if item.is_a?(Hash)
          item.symbolize_keys
        else
          raise ArgumentError, "Action menu items must be Hashes"
        end
      end
    end
  end
end