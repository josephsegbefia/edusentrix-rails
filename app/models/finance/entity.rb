# frozen_string_literal: true

module Finance
  class Entity < ApplicationRecord
    belongs_to :school
    has_one :book, class_name: "Finance::Book", inverse_of: :entity

    validates :legal_name, presence: true, length: { maximum: 160 }
  end
end
