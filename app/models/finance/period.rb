# frozen_string_literal: true

module Finance
  class Period < ApplicationRecord
    belongs_to :book
    belongs_to :latest_decision, class_name: "Finance::Request", optional: true

    validates :starts_on, :ends_on, presence: true
  end
end
