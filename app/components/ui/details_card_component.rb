# frozen_string_literal: true

module Ui
  # Read-only label/value pairs, suitable for a calendar or record summary.
  class DetailsCardComponent < ApplicationComponent
    include Ui::CardStyleHelpers

    renders_one :actions
    renders_one :footer

    def initialize(title:, items:, icon: "info", description: nil, appearance: :default, tone: :violet, **html)
      @title = title
      @items = items
      @icon = icon
      @description = description
      @appearance = appearance.to_sym
      @tone = tone
      raise ArgumentError, "Invalid details appearance" unless %i[default calendar profile].include?(@appearance)
      @html = html
    end

    def call
      content
      header_actions = actions.to_s if actions?
      card_footer = footer.to_s if footer?
      render Ui::CardComponent.new(title: @title, description: @description, icon: @icon, class: token_list("es-details-card", "es-details-card--#{@appearance}", card_style_classes(@tone), @html.delete(:class)), **@html) do |card|
        card.with_actions { header_actions } if header_actions.present?
        card.with_footer { card_footer } if card_footer.present?
        content_tag(:dl, class: "es-card-details") do
          safe_join(@items.map do |item|
            content_tag(:div, class: token_list("es-card-details__item", { "es-card-details__item--full" => item[:full] })) do
              safe_join([
                content_tag(:dt, item.fetch(:label), class: "es-card-details__label"),
                content_tag(:dd, item.fetch(:value), class: token_list("es-card-details__value", { "is-empty" => item[:empty] }))
              ])
            end
          end)
        end
      end
    end
  end
end
