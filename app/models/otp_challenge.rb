# frozen_string_literal: true

class OtpChallenge < ApplicationRecord
  PURPOSES = %w[registration sign_in invitation_accept step_up].freeze
  STATUSES = %w[pending consumed expired locked].freeze

  belongs_to :user, optional: true

  validates :purpose, inclusion: { in: PURPOSES }
  validates :status, inclusion: { in: STATUSES }
  validates :destination_e164, presence: true, format: { with: /\A\+[1-9]\d{7,14}\z/ }
  validates :country_code, presence: true, format: { with: /\A[A-Z]{2}\z/ }
  validates :code_digest, presence: true
  validates :expires_at, :last_sent_at, presence: true
  validates :max_attempts, numericality: { only_integer: true, greater_than: 0 }
  validates :attempt_count, numericality: { only_integer: true, greater_than_or_equal_to: 0 }

  scope :pending, -> { where(status: "pending") }
  scope :active, -> { pending.where("expires_at > ?", Time.current).where(consumed_at: nil) }

  def pending?
    status == "pending"
  end

  def consumed?
    status == "consumed"
  end

  def expired?
    status == "expired" || (pending? && expires_at <= Time.current)
  end

  def locked?
    status == "locked"
  end

  def verifyable?
    pending? && !expired? && !locked? && consumed_at.nil?
  end
end