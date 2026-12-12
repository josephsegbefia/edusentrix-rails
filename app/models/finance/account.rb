# frozen_string_literal: true

module Finance
  class Account < ApplicationRecord
    CLASSIFICATIONS = %w[asset liability equity income expense].freeze
    USAGES = %w[general control clearing].freeze

    belongs_to :book
    belongs_to :parent, class_name: "Finance::Account", optional: true

    validates :code, format: { with: /\A[a-zA-Z0-9.-]{1,24}\z/ }, uniqueness: { scope: :book_id }
    validates :name, presence: true, length: { maximum: 120 }
    validates :classification, inclusion: { in: CLASSIFICATIONS }
    validates :usage, inclusion: { in: USAGES }
    validate :valid_parent

    private

    def valid_parent
      return unless parent
      return if parent.book_id == book_id && !parent.posting && parent.classification == classification && parent != self

      errors.add(:parent, "must be a grouping account of the same classification in this book")
    end
  end
end
