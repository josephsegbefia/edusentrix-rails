# frozen_string_literal: true

class CommunicationUsageRecord < ApplicationRecord
  MEASUREMENT_CLASSES = %w[
    estimated measured provider_confirmed_usage provider_confirmed_cost unknown_cost
  ].freeze

  belongs_to :organisation
  belongs_to :school, optional: true
  belongs_to :communication_delivery, optional: true

  validates :channel, :category, :measurement_class, :recorded_at, presence: true
  validates :measurement_class, inclusion: { in: MEASUREMENT_CLASSES }
  validates :idempotency_key, uniqueness: true, allow_nil: true
end
