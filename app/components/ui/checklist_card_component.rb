# frozen_string_literal: true

module Ui
  # Items: { label:, description:, complete:, href: }. Readiness is caller-owned.
  class ChecklistCardComponent < ApplicationComponent
    def initialize(title:, items:, description: nil, icon: "clipboard-check", optional: false, appearance: :steps, empty_message: "No steps are available.", **html)
      @title = title
      @items = items
      @description = description
      @icon = icon
      @optional = optional
      @appearance = appearance.to_sym
      raise ArgumentError, "Invalid checklist appearance" unless %i[steps readiness].include?(@appearance)

      @next_index = @items.index { |item| !item[:complete] && item[:href].present? }
      @empty_message = empty_message
      @html = html
    end

    def call
      complete = @items.count { |item| item[:complete] }
      render Ui::CardComponent.new(title: @title, description: @description, icon: @icon, class: token_list("es-checklist-card", "es-checklist-card--#{@appearance}", @html.delete(:class)), **@html) do |card|
        card.with_actions do
          safe_join([
            (render(Ui::BadgeComponent.new(text: "Optional", tone: :neutral)) if @optional),
            (render(Ui::BadgeComponent.new(text: "Complete", tone: :success)) if @items.any? && complete == @items.size)
          ].compact)
        end
        if @items.empty?
          render Ui::EmptyStateComponent.new(title: @empty_message, icon: @icon, compact: true)
        else
          safe_join([
            render(Ui::ProgressComponent.new(value: complete, max: @items.size, label: @title, detail: "#{complete} of #{@items.size} complete", style: "--es-progress-segments: #{@items.size}")),
            content_tag(:ul, class: token_list("es-checklist", { "es-checklist--milestones" => @appearance == :readiness })) do
              safe_join(@items.each_with_index.map { |item, index| checklist_item(item, index) })
            end
          ])
        end
      end
    end

    private

    def checklist_item(item, index)
      content_tag(:li) do
        content_tag(item[:href].present? ? :a : :div, href: item[:href], class: token_list("es-checklist__row", { "is-complete" => item[:complete], "is-next" => @next_index == index })) do
          if @appearance == :readiness
            readiness_item(item)
          else
            safe_join([
            content_tag(:span, class: "es-checklist__marker", "aria-hidden": true) do
              item[:complete] ? render(Ui::IconComponent.new(name: "check", size: :sm)) : (index + 1).to_s
            end,
            content_tag(:span, class: "es-checklist__copy") do
              safe_join([
                content_tag(:span, item[:complete] ? "Complete: " : "Not complete: ", class: "es-sr-only"),
                content_tag(:span, item.fetch(:label), class: "es-checklist__label"),
                (content_tag(:span, item[:description], class: "es-checklist__description") if item[:description].present?)
              ].compact)
            end,
            (content_tag(:span, "Next", class: "es-checklist__next") if @next_index == index),
            (render(Ui::IconComponent.new(name: "chevron-right", size: :sm, class: "es-card__arrow")) if item[:href].present?)
            ].compact)
          end
        end
      end
    end

    def readiness_item(item)
      safe_join([
        content_tag(:span, class: "es-milestone__top") do
          safe_join([
            render(Ui::IconBadgeComponent.new(icon: item[:icon] || @icon, tone: item[:complete] ? :success : :info, size: :sm)),
            content_tag(:span, item[:complete] ? "Ready" : "To do", class: "es-milestone__status")
          ])
        end,
        content_tag(:span, class: "es-checklist__copy") do
          safe_join([
            content_tag(:span, item[:complete] ? "Complete: " : "Not complete: ", class: "es-sr-only"),
            content_tag(:span, item.fetch(:label), class: "es-checklist__label"),
            (content_tag(:span, item[:description], class: "es-checklist__description") if item[:description].present?)
          ].compact)
        end
      ])
    end
  end
end
