# frozen_string_literal: true

module Ui
  class DrawerComponent < ApplicationComponent
    SIDES = { left: :start, right: :end }.freeze

    renders_one :footer
    renders_one :trigger

    def initialize(
      title: nil,
      description: nil,
      side: :right,
      dismissible: true,
      open: false,
      id: nil,
      footer: nil,
      **html
    )
      @title = title
      @description = description
      @side = side.to_sym
      @dismissible = dismissible
      @open = open
      @id = id || "es-drawer-#{object_id.abs}"
      @footer_content = footer
      @html = html
      raise ArgumentError, "Invalid side: #{@side}" unless SIDES.key?(@side)
    end

    def call
      content_tag(:div, class: @html.delete(:class), data: drawer_stimulus_data, **@html) do
        safe_join([(trigger if trigger?), backdrop, panel].compact)
      end
    end

    private

    def drawer_stimulus_data
      {
        controller: "drawer",
        drawer_open_value: @open,
        drawer_dismissible_value: @dismissible,
        drawer_overlay_id_value: @id
      }
    end

    def backdrop
      content_tag(
        :div,
        nil,
        class: "es-backdrop",
        hidden: !@open,
        data: { drawer_target: "backdrop", action: "click->drawer#backdropClick" }
      )
    end

    def panel
      content_tag(
        :div,
        class: token_list("es-drawer", "es-drawer--#{SIDES.fetch(@side)}"),
        id: @id,
        role: "dialog",
        "aria-modal": "true",
        "aria-labelledby": (@title ? title_id : nil),
        "aria-describedby": (@description.present? ? description_id : nil),
        hidden: !@open,
        data: { drawer_target: "panel" }
      ) do
        safe_join([header, body_section, footer_section].compact)
      end
    end

    def header
      return nil if @title.blank? && !@dismissible

      content_tag(:header, class: "es-drawer__header") do
        safe_join([
          content_tag(:div) do
            safe_join([
              (@title ? content_tag(:h2, @title, class: "es-drawer__title", id: title_id) : nil),
              (@description ? content_tag(:p, @description, class: "es-drawer__description", id: description_id) : nil)
            ].compact)
          end,
          (@dismissible ? close_button : nil)
        ].compact)
      end
    end

    def body_section
      return nil if content.blank?

      content_tag(:div, class: "es-drawer__body") { content }
    end

    def footer_section
      markup = if footer?
        footer
      elsif @footer_content.present?
        @footer_content.is_a?(Proc) ? @footer_content.call : @footer_content
      end
      return nil if markup.blank?

      content_tag(:footer, markup, class: "es-drawer__footer")
    end

    def close_button
      render(
        Ui::IconButtonComponent.new(
          icon: "x",
          label: "Close drawer",
          size: :sm,
          data: { action: "drawer#close" }
        )
      )
    end

    def title_id
      "#{@id}-title"
    end

    def description_id
      "#{@id}-description"
    end
  end
end