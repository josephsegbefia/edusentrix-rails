# frozen_string_literal: true

module Commercial
  class BillingAccount < ApplicationRecord
    self.table_name = "commercial_billing_accounts"

    belongs_to :organisation
    belongs_to :school, optional: true
    has_many :quotes, class_name: "Commercial::Quote", dependent: :restrict_with_exception
    has_many :subscriptions, class_name: "Commercial::Subscription", dependent: :restrict_with_exception
    has_many :invoices, class_name: "Commercial::Invoice", dependent: :restrict_with_exception

    validates :currency, :market_code, :status, presence: true
    validate :school_belongs_to_organisation

    private

    def school_belongs_to_organisation
      return if school.blank?
      return if school.organisation_id == organisation_id

      errors.add(:school_id, "must belong to organisation")
    end
  end
end
