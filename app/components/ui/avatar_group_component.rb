# frozen_string_literal: true
module Ui
  class AvatarGroupComponent < ApplicationComponent
    def initialize(people:, max: 4, **html)
      @people = people
      @max = max
      @html = html
    end
    def call
      shown = @people.first(@max)
      overflow = @people.size - shown.size
      content_tag(:div, class: token_list("es-avatar-group", @html.delete(:class)), **@html) do
        safe_join([
          *shown.map { |p| render(Ui::AvatarComponent.new(name: p[:name], src: p[:src], size: :sm)) },
          (overflow.positive? ? content_tag(:span, "+#{overflow}", class: "es-avatar es-avatar--sm es-avatar--more", "aria-label": "#{overflow} more") : nil)
        ].compact)
      end
    end
  end
end
