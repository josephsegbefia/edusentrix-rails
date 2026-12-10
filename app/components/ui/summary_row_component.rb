# frozen_string_literal: true

module Ui
  # Compact count/value summary for a card body or footer.
  class SummaryRowComponent < ApplicationComponent
    include Ui::CardStyleHelpers

    renders_one :action

    def initialize(title:, value:, description: nil, icon: nil, tone: :slate)
      @title = title
      @value = value
      @description = description
      @icon = icon
      @tone = tone
    end

    def call
      content
      content_tag(:div, class: token_list("es-card-summary", card_style_classes(@tone))) do
        safe_join([
          (render(Ui::IconBadgeComponent.new(icon: @icon, tone: :neutral, size: :sm)) if @icon),
          content_tag(:div, class: "es-card-summary__copy") do
            safe_join([
              content_tag(:h3, @title, class: "es-card-summary__label"),
              content_tag(:p, class: "es-card-summary__value") do
                safe_join([ content_tag(:strong, @value), @description ].compact, " ")
              end
            ])
          end,
          (action if action?)
        ].compact)
      end
    end
  end
end
