# frozen_string_literal: true

module Ui
  class PopoverComponent < ApplicationComponent
    renders_one :trigger

    def initialize(placement: "bottom", open: false, id: nil, **html)
      @placement = placement
      @open = open
      @id = id || "es-popover-#{object_id.abs}"
      @html = html
    end

    def call
      content_tag(:div, class: token_list("es-popover-root", @html.delete(:class)), data: popover_stimulus_data, **@html) do
        safe_join([trigger_wrapper, floating_panel])
      end
    end

    private

    def popover_stimulus_data
      {
        controller: "popover",
        popover_open_value: @open,
        popover_placement_value: @placement,
        popover_overlay_id_value: @id
      }
    end

    def trigger_wrapper
      raise ArgumentError, "Popover requires a trigger slot" unless trigger?

      content_tag(
        :div,
        trigger,
        data: {
          popover_target: "triggerAnchor",
          action: "click->popover#toggle keydown->popover#onTriggerKeydown"
        }
      )
    end

    def floating_panel
      content_tag(
        :div,
        class: "es-popover",
        id: @id,
        role: "dialog",
        hidden: !@open,
        tabindex: "-1",
        data: { popover_target: "panel" }
      ) do
        content
      end
    end
  end
end