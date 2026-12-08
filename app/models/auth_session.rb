# frozen_string_literal: true

class AuthSession < ApplicationRecord
  belongs_to :user
  belongs_to :membership, optional: true

  validates :token_digest, presence: true, uniqueness: true
  validates :expires_at, :last_seen_at, :absolute_expires_at, presence: true
  validate :membership_belongs_to_user

  scope :active, -> {
    where(revoked_at: nil)
      .where("expires_at > ?", Time.current)
      .where("absolute_expires_at > ?", Time.current)
  }

  def active?
    revoked_at.nil? && expires_at > Time.current && absolute_expires_at > Time.current
  end

  def revoke!
    update!(revoked_at: Time.current)
  end

  private

  def membership_belongs_to_user
    return if membership.blank?

    errors.add(:membership, "must belong to the session user") if membership.user_id != user_id
  end
end