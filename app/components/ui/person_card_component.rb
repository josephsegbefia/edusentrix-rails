# frozen_string_literal: true

module Ui
  # Shared directory identity card for students, staff and contacts. The caller
  # supplies only supported facts; navigation is one clear, accessible link.
  class PersonCardComponent < ApplicationComponent
    def initialize(name:, href:, subtitle: nil, identifier: nil, status: nil, badge: nil, details: [], **html)
      @name, @href, @subtitle, @identifier = name, href, subtitle, identifier
      @status, @badge, @details, @html = status, badge, details, html
    end

    def call
      link_to(@href, class: token_list("es-person-card", @html.delete(:class)), aria: { label: "View #{@name}" }, **@html) do
        safe_join([
          content_tag(:div, class: "es-person-card__identity") do
            safe_join([
              render(Ui::AvatarComponent.new(name: @name, size: :lg)),
              content_tag(:div, class: "es-person-card__name-group") do
                safe_join([
                  content_tag(:span, @identifier.presence || "School record", class: "es-person-card__identifier"),
                  content_tag(:h3, @name, class: "es-person-card__name"),
                  (content_tag(:p, @subtitle, class: "es-person-card__subtitle") if @subtitle)
                ].compact)
              end,
              render(Ui::IconComponent.new(name: "arrow-up-right", size: :sm, class: "es-person-card__arrow"))
            ])
          end,
          content_tag(:div, class: "es-person-card__badges") do
            safe_join([
              (content_tag(:span, @status.humanize, class: token_list("es-badge", @status == "active" ? "es-badge--ok" : "es-badge--muted")) if @status),
              (content_tag(:span, @badge, class: "es-badge es-badge--info") if @badge)
            ].compact)
          end,
          content_tag(:dl, class: "es-person-card__details") do
            safe_join(@details.map do |detail|
              content_tag(:div) do
                safe_join([
                  content_tag(:dt) { safe_join([ render(Ui::IconComponent.new(name: detail.fetch(:icon), size: :sm)), detail.fetch(:label) ]) },
                  content_tag(:dd, detail.fetch(:value))
                ])
              end
            end)
          end
        ])
      end
    end
  end
end
