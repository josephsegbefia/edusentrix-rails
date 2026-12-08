# frozen_string_literal: true

module Ui
  class SheetComponent < ApplicationComponent
    renders_one :footer
    renders_one :trigger

    def initialize(
      title: nil,
      description: nil,
      dismissible: true,
      open: false,
      responsive_md: true,
      id: nil,
      footer: nil,
      **html
    )
      @title = title
      @description = description
      @dismissible = dismissible
      @open = open
      @responsive_md = responsive_md
      @id = id || "es-sheet-#{object_id.abs}"
      @footer_content = footer
      @html = html
    end

    def call
      content_tag(:div, class: @html.delete(:class), data: sheet_stimulus_data, **@html) do
        safe_join([(trigger if trigger?), backdrop, panel].compact)
      end
    end

    private

    def sheet_stimulus_data
      {
        controller: "sheet",
        sheet_open_value: @open,
        sheet_dismissible_value: @dismissible,
        sheet_overlay_id_value: @id
      }
    end

    def backdrop
      content_tag(
        :div,
        nil,
        class: "es-backdrop",
        hidden: !@open,
        data: { sheet_target: "backdrop", action: "click->sheet#backdropClick" }
      )
    end

    def panel
      content_tag(
        :div,
        class: token_list("es-sheet", { "es-sheet--responsive-md" => @responsive_md }),
        id: @id,
        role: "dialog",
        "aria-modal": "true",
        "aria-labelledby": (@title ? title_id : nil),
        "aria-describedby": (@description.present? ? description_id : nil),
        hidden: !@open,
        data: { sheet_target: "panel" }
      ) do
        safe_join([
          content_tag(:div, nil, class: "es-sheet__handle", "aria-hidden": true),
          header,
          body_section,
          footer_section
        ].compact)
      end
    end

    def header
      return nil if @title.blank? && !@dismissible

      content_tag(:header, class: "es-sheet__header") do
        safe_join([
          content_tag(:div) do
            safe_join([
              (@title ? content_tag(:h2, @title, class: "es-sheet__title", id: title_id) : nil),
              (@description ? content_tag(:p, @description, class: "es-sheet__description", id: description_id) : nil)
            ].compact)
          end,
          (@dismissible ? close_button : nil)
        ].compact)
      end
    end

    def body_section
      return nil if content.blank?

      content_tag(:div, class: "es-sheet__body") { content }
    end

    def footer_section
      markup = if footer?
        footer
      elsif @footer_content.present?
        @footer_content.is_a?(Proc) ? @footer_content.call : @footer_content
      end
      return nil if markup.blank?

      content_tag(:footer, markup, class: "es-sheet__footer")
    end

    def close_button
      render(
        Ui::IconButtonComponent.new(
          icon: "x",
          label: "Close sheet",
          size: :sm,
          data: { action: "sheet#close" }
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