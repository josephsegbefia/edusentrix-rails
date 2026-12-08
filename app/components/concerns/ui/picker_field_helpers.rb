# frozen_string_literal: true

module Ui
  module PickerFieldHelpers
    extend ActiveSupport::Concern

    private

    def picker_field_id(name, id)
      id.presence || name.to_s.gsub(/[\[\]]+/, "_").gsub(/_+\z/, "")
    end

    def picker_described_by(field_id, hint, error)
      ids = []
      ids << "#{field_id}-hint" if hint.present?
      ids << "#{field_id}-error" if error.present?
      ids.join(" ").presence
    end

    def picker_chrome(label:, field_id:, hint:, error:, required:)
      safe_join([
        (label ? render(Ui::LabelComponent.new(text: label, for_id: field_id, required: required)) : nil),
        (hint ? render(Ui::FieldHintComponent.new(text: hint, id: "#{field_id}-hint")) : nil),
        render(Ui::FieldErrorComponent.new(text: error, id: "#{field_id}-error"))
      ].compact)
    end
  end
end