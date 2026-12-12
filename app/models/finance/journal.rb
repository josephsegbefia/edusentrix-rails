# frozen_string_literal: true

module Finance
  class Journal < ApplicationRecord
    belongs_to :book
    belongs_to :period
    belongs_to :request
    belongs_to :reversal_of, class_name: "Finance::Journal", optional: true
    has_many :lines, class_name: "Finance::Line"
    scope :posted, -> { where.not(posted_at: nil) }
  end
end
