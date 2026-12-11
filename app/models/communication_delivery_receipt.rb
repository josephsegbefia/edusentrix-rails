# frozen_string_literal: true

class CommunicationDeliveryReceipt < ApplicationRecord
  self.record_timestamps = false

  belongs_to :communication_delivery

  validates :event_type, :provider, :occurred_at, :verification_status, presence: true
  validates :verification_status, inclusion: { in: %w[verified unverified rejected] }

  before_validation :stamp_created_at

  private

  def stamp_created_at
    self.created_at ||= Time.current
  end
end
