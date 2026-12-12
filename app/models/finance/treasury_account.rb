# frozen_string_literal: true

module Finance
  class TreasuryAccount < ApplicationRecord
    KINDS = %w[bank mobile_money cash_office petty_cash provider_clearing other].freeze

    belongs_to :book
    belongs_to :account
    belongs_to :campus, optional: true
    delegate :currency, to: :book

    validates :kind, inclusion: { in: KINDS }
    validates :name, presence: true, length: { maximum: 120 }
    validates :institution, length: { maximum: 120 }
    validates :identifier_suffix, format: { with: /\A[0-9]{4}\z/ }, allow_nil: true
    validate :valid_linkage

    private

    def valid_linkage
      if account && !(account.book_id == book_id && account.active && account.posting && account.classification == "asset" && account.usage != "control")
        errors.add(:account, "must be an active posting asset in this book")
      end
      errors.add(:campus, "must belong to this school") if campus && campus.school_id != book&.school&.id
    end
  end
end
