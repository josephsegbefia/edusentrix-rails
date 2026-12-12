# frozen_string_literal: true

module Ui
  class DialogComponent < ApplicationComponent
    SIZES = %i[sm md lg xl full].freeze

    renders_one :footer
    renders_one :trigger

    def initialize(
      title: nil,
      description: nil,
      size: :md,
      dismissible: true,
      open: false,
      id: nil,
      footer: nil,
      appearance: :default,
      icon: nil,
      icon_tone: :brand,
      **html
    )
      @title = title
      @description = description
      @size = size.to_sym
      @dismissible = dismissible
      @open = open
      @id = id || "es-dialog-#{object_id.abs}"
      @footer_content = footer
      @appearance = appearance.to_sym
      @icon = icon
      @icon_tone = icon_tone.to_sym
      @html = html
      raise ArgumentError, "Invalid size: #{@size}" unless SIZES.include?(@size)
      raise ArgumentError, "Invalid dialog appearance" unless %i[default form].include?(@appearance)
      raise ArgumentError, "Invalid icon tone" unless Ui::IconBadgeComponent::TONES.include?(@icon_tone)
    end

    def call
      html = @html.dup
      extra_class = html.delete(:class)
      extra_data = normalize_data_hash(html.delete(:data))

      content_tag(
        :div,
        class: token_list("es-dialog-host--#{@appearance}", extra_class),
        data: merge_stimulus_data(dialog_stimulus_data, extra_data),
        **html
      ) do
        safe_join([ (trigger if trigger?), backdrop, panel ].compact)
      end
    end

    private

    def dialog_stimulus_data
      {
        controller: "dialog",
        dialog_open_value: @open,
        dialog_dismissible_value: @dismissible,
        dialog_overlay_id_value: @id
      }
    end

    def normalize_data_hash(data)
      return {} if data.blank?

      data.to_h.transform_keys(&:to_sym)
    end

    def merge_stimulus_data(base, extra)
      controllers = [ base[:controller], extra[:controller] ].compact.flat_map { |value| value.to_s.split(/\s+/) }.uniq
      base.merge(extra).merge(controller: controllers.join(" ").presence)
    end

    def backdrop
      content_tag(
        :div,
        nil,
        class: "es-backdrop",
        hidden: !@open,
        data: {
          dialog_target: "backdrop",
          action: "click->dialog#backdropClick"
        }
      )
    end

    def panel
      content_tag(
        :div,
        class: token_list("es-dialog", "es-dialog--#{@size}"),
        id: @id,
        role: "dialog",
        "aria-modal": "true",
        "aria-labelledby": (@title ? title_id : nil),
        "aria-describedby": aria_describedby,
        hidden: !@open,
        data: { dialog_target: "panel" }
      ) do
        safe_join([ header, body_section, footer_section ].compact)
      end
    end

    def header
      return nil if @title.blank? && !@dismissible

      content_tag(:header, class: "es-dialog__header") do
        safe_join([
          content_tag(:div) do
            safe_join([
              (render(Ui::IconBadgeComponent.new(icon: @icon, tone: @icon_tone)) if @icon),
              content_tag(:div) do
                safe_join([
                  (@title ? content_tag(:h2, @title, class: "es-dialog__title", id: title_id) : nil),
                  (@description.presence ? content_tag(:p, @description, class: "es-dialog__description", id: description_id) : nil)
                ].compact)
              end
            ].compact)
          end,
          (@dismissible ? close_button : nil)
        ].compact)
      end
    end

    def body_section
      return nil if content.blank?

      content_tag(:div, class: "es-dialog__body") { content }
    end

    def footer_section
      markup = if footer?
        footer
      elsif @footer_content.present?
        @footer_content.is_a?(Proc) ? @footer_content.call : @footer_content
      end
      return nil if markup.blank?

      content_tag(:footer, markup, class: "es-dialog__footer")
    end

    def close_button
      render(
        Ui::IconButtonComponent.new(
          icon: "x",
          label: "Close dialog",
          size: :sm,
          data: { action: "click->dialog#close" }
        )
      )
    end

    def title_id
      "#{@id}-title"
    end

    def description_id
      "#{@id}-description"
    end

    def aria_describedby
      @description.present? ? description_id : nil
    end
  end
end
