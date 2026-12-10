# frozen_string_literal: true

module Ui
  class IconBadgeComponent < ApplicationComponent
    TONES = %i[brand info success warning neutral].freeze
    SIZES = %i[sm md].freeze

    def initialize(icon:, tone: :brand, size: :md)
      @icon = icon
      @tone = tone.to_sym
      @size = size.to_sym
      raise ArgumentError, "Invalid icon badge tone" unless TONES.include?(@tone)
      raise ArgumentError, "Invalid icon badge size" unless SIZES.include?(@size)
    end

    def call
      content_tag(:span, class: "es-icon-tile es-icon-tile--#{@tone} es-icon-tile--#{@size}", "aria-hidden": true) do
        render Ui::IconComponent.new(name: @icon, size: :md)
      end
    end
  end
end
