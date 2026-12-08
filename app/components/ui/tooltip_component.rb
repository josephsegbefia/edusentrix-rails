# frozen_string_literal: true

module Ui
  # Supplementary hints on hover/focus only — never rely on a tooltip alone for essential
  # information users must see to complete a task (use visible text or an accessible label).
  class TooltipComponent < ApplicationComponent
    def initialize(text:, placement: "top", id: nil, **html)
      @text = text
      @placement = placement
      @id = id || "es-tooltip-#{object_id.abs}"
      @html = html
    end

    def call
      content_tag(:span, class: token_list("es-tooltip-root", @html.delete(:class)), data: tooltip_stimulus_data, **@html) do
        safe_join([trigger_node, floating_tooltip])
      end
    end

    private

    def tooltip_stimulus_data
      {
        controller: "tooltip",
        tooltip_text_value: @text,
        tooltip_placement_value: @placement,
        tooltip_overlay_id_value: @id
      }
    end

    def trigger_node
      content_tag(
        :span,
        content,
        class: "es-tooltip-root__anchor",
        data: {
          tooltip_target: "trigger",
          action: [
            "mouseenter->tooltip#show",
            "mouseleave->tooltip#hide",
            "focusin->tooltip#show",
            "focusout->tooltip#hide"
          ].join(" ")
        },
        "aria-describedby": tooltip_id
      )
    end

    def floating_tooltip
      content_tag(
        :span,
        @text,
        id: tooltip_id,
        class: "es-tooltip",
        role: "tooltip",
        hidden: true,
        data: { tooltip_target: "floating" }
      )
    end

    def tooltip_id
      @id
    end
  end
end