# frozen_string_literal: true

module Workspace
  # Multi-step academic setup wizard hosted inside Ui::DialogComponent.
  class ModalWizardComponent < ApplicationComponent
    renders_one :trigger
    renders_one :footer

    def initialize(
      title:,
      id:,
      description: nil,
      size: :lg,
      steps: nil,
      current: nil,
      open: false,
      **html
    )
      @title = title
      @id = id
      @description = description
      @size = size
      @steps = Array(steps)
      @current = current
      @open = open
      @html = html
    end

    def call
      render(
        Ui::DialogComponent.new(
          title: @title,
          description: @description,
          id: @id,
          size: @size,
          open: @open,
          **@html
        )
      ) do |dialog|
        dialog.with_trigger { trigger } if trigger?
        dialog.with_footer { footer } if footer?

        tag.div(class: "es-modal-wizard") do
          safe_join([
            (@steps.any? && @current.present? ? helpers.render("workspace/shared/wizard_steps", steps: @steps, current: @current) : nil),
            content
          ].compact)
        end
      end
    end
  end
end
