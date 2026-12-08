# frozen_string_literal: true
module Ui
  class ContainerComponent < ApplicationComponent
    def initialize(narrow: false, **html)
      @narrow = narrow
      @html = html
    end
    def call
      content_tag(:div, content, class: token_list("es-container", { "es-container--narrow" => @narrow }, @html.delete(:class)), **@html)
    end
  end
end
