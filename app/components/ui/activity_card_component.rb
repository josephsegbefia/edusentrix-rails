# frozen_string_literal: true

module Ui
  # Items: { title:, description:, icon: }. Receives already scoped activity.
  class ActivityCardComponent < ApplicationComponent
    def initialize(items:, title: "Recent activity", description: nil, empty_message: "No recent activity yet.", **html)
      @items = items
      @title = title
      @description = description
      @empty_message = empty_message
      @html = html
    end

    def call
      render Ui::CardComponent.new(title: @title, description: @description, icon: "activity", class: token_list("es-activity-card", @html.delete(:class)), **@html) do |card|
        if @items.any?
          card.with_actions { render Ui::BadgeComponent.new(text: "#{@items.size} #{'update'.pluralize(@items.size)}", tone: :neutral) }
        end
        if @items.empty?
          render Ui::EmptyStateComponent.new(title: @empty_message, description: "Updates will appear here as your team gets things done.", icon: "activity", compact: true)
        else
          content_tag(:ol, class: "es-card-feed") do
            safe_join(@items.map do |item|
              content_tag(:li, class: "es-card-feed__item") do
                safe_join([
                  render(Ui::IconBadgeComponent.new(icon: item[:icon] || "activity", tone: :neutral, size: :sm)),
                  content_tag(:div, class: "es-card-feed__copy") do
                    safe_join([
                      content_tag(:p, item.fetch(:title), class: "es-card-feed__title"),
                      (content_tag(:p, item[:description], class: "es-card-feed__description") if item[:description])
                    ].compact)
                  end
                ])
              end
            end)
          end
        end
      end
    end
  end
end
