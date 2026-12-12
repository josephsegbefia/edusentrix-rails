# frozen_string_literal: true

module Finance
  class Grant < ApplicationRecord
    belongs_to :book
    belongs_to :membership
    belongs_to :campus, optional: true
    belongs_to :treasury_account, optional: true

    scope :current, -> { where(revoked_at: nil) }
  end
end
