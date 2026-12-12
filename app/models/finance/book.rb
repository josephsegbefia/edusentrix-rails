# frozen_string_literal: true

module Finance
  class Book < ApplicationRecord
    belongs_to :entity, inverse_of: :book
    delegate :school, to: :entity
    has_many :accounts, class_name: "Finance::Account"
    has_many :treasury_accounts, class_name: "Finance::TreasuryAccount"
    has_many :periods, class_name: "Finance::Period"
    has_many :requests, class_name: "Finance::Request"
    has_many :journals, class_name: "Finance::Journal"
    has_many :grants, class_name: "Finance::Grant"

    def self.for_school(school)
      joins(:entity).find_by(finance_entities: { school_id: school.id })
    end
  end
end
