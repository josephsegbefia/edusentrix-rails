# frozen_string_literal: true

class User < ApplicationRecord
  include InstitutionalLifecycle

  has_many :memberships, dependent: :restrict_with_exception, inverse_of: :user
  has_many :role_assignments, through: :memberships
  has_many :auth_sessions, dependent: :delete_all
  has_many :otp_challenges, dependent: :nullify
  has_one :onboarding_draft, dependent: :destroy
  has_many :sent_invitations, class_name: "Invitation", foreign_key: :invited_by_id, dependent: :restrict_with_exception, inverse_of: :invited_by
  has_many :accepted_invitations, class_name: "Invitation", foreign_key: :accepted_by_id, dependent: :nullify, inverse_of: :accepted_by

  validates :display_name, presence: true
  validates :primary_email, uniqueness: { allow_nil: true }, format: { with: URI::MailTo::EMAIL_REGEXP, allow_nil: true }
  validates :primary_phone_e164,
            uniqueness: { allow_nil: true },
            format: { with: /\A\+[1-9]\d{7,14}\z/, allow_nil: true }
  validate :verified_contacts_require_values

  before_validation :normalize_contacts

  def email_verified?
    email_verified_at.present?
  end

  def phone_verified?
    phone_verified_at.present?
  end

  def platform_operator?
    platform_operator
  end

  private

  def normalize_contacts
    self.primary_email = primary_email.to_s.strip.downcase.presence
    self.primary_phone_e164 = primary_phone_e164.to_s.strip.presence
  end

  def verified_contacts_require_values
    errors.add(:email_verified_at, "requires primary_email") if email_verified_at.present? && primary_email.blank?
    errors.add(:phone_verified_at, "requires primary_phone_e164") if phone_verified_at.present? && primary_phone_e164.blank?
  end
end
