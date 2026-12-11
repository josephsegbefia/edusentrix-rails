# frozen_string_literal: true

module ApplicationHelper
  def mask_destination(value)
    text = value.to_s
    return text if text.length < 8

    "#{text[0, 4]}****#{text[-3, 3]}"
  end
end
