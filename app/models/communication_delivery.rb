# frozen_string_literal: true

class CommunicationDelivery < ApplicationRecord
  self.record_timestamps = false

  CHANNELS = %w[sms email in_app].freeze
  STATUSES = %w[
    pending scheduled queued processing simulated suppressed cancelled
    sandbox_accepted accepted delivered failed undeliverable unknown
  ].freeze
  CATEGORIES = Communications::Categories::ALL

  belongs_to :organisation, optional: true
  belongs_to :school, optional: true
  has_many :communication_delivery_receipts, dependent: :restrict_with_exception
  has_many :communication_usage_records, dependent: :nullify

  validates :channel, inclusion: { in: CHANNELS }
  validates :status, inclusion: { in: STATUSES }
  validates :category, inclusion: { in: CATEGORIES }
  validates :destination, :template_key, presence: true
  validates :created_at, presence: true
  validates :idempotency_key, uniqueness: true, allow_nil: true

  scope :for_school, ->(school) { where(school_id: school.id) }
  scope :for_organisation, ->(organisation) { where(organisation_id: organisation.id) }
  scope :external_facing, -> { where.not(status: %w[simulated suppressed cancelled pending]) }
  scope :recorded_only, -> { where(status: "simulated") }
  scope :claimable, -> {
    where(status: %w[queued failed])
      .where("available_at IS NULL OR available_at <= ?", Time.current)
  }

  before_validation :stamp_created_at

  def decrypt_secure_payload
    Communications::SecurePayload.decrypt(secure_payload)
  end

  def decrypt_body
    Communications::SecurePayload.decrypt(body_ciphertext)
  end

  def encrypt_body!(body)
    self.body_ciphertext = Communications::SecurePayload.encrypt(body)
  end

  def recorded_simulation?
    status == "simulated"
  end

  def confirmed_delivery?
    status == "delivered"
  end

  def provider_accepted?
    status.in?(%w[accepted sandbox_accepted delivered])
  end

  private

  def stamp_created_at
    self.created_at ||= Time.current
  end
end
