# frozen_string_literal: true

class CommunicationDelivery < ApplicationRecord
  self.record_timestamps = false

  CHANNELS = %w[sms].freeze
  STATUSES = %w[simulated suppressed sandbox_accepted accepted failed].freeze

  validates :channel, inclusion: { in: CHANNELS }
  validates :status, inclusion: { in: STATUSES }
  validates :destination, :template_key, presence: true
  validates :created_at, presence: true

  before_validation :stamp_created_at

  def decrypt_secure_payload
    Communications::SecurePayload.decrypt(secure_payload)
  end

  private

  def stamp_created_at
    self.created_at ||= Time.current
  end
end