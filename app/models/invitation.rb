# frozen_string_literal: true

class Invitation < ApplicationRecord
  SCOPE_TYPES = Membership::SCOPE_TYPES
  STATUSES = %w[pending accepted expired revoked].freeze

  belongs_to :organisation
  belongs_to :school, optional: true
  belongs_to :campus, optional: true
  belongs_to :invited_by, class_name: "User"
  belongs_to :accepted_by, class_name: "User", optional: true

  validates :destination_e164, presence: true, format: { with: /\A\+[1-9]\d{7,14}\z/ }
  validates :role_key, inclusion: { in: Authorization::RoleCatalogue.keys }
  validates :token_digest, presence: true, uniqueness: true
  validates :status, inclusion: { in: STATUSES }
  validates :scope_type, inclusion: { in: SCOPE_TYPES }
  validates :expires_at, presence: true
  validate :scope_shape_consistency
  validate :ancestry_consistency

  scope :pending, -> { where(status: "pending") }

  def pending?
    status == "pending" && expires_at > Time.current
  end

  private

  def scope_shape_consistency
    case scope_type
    when "organisation"
      errors.add(:school_id, "must be blank for organisation scope") if school_id.present?
      errors.add(:campus_id, "must be blank for organisation scope") if campus_id.present?
    when "school"
      errors.add(:school_id, "is required for school scope") if school_id.blank?
      errors.add(:campus_id, "must be blank for school scope") if campus_id.present?
    when "campus"
      errors.add(:school_id, "is required for campus scope") if school_id.blank?
      errors.add(:campus_id, "is required for campus scope") if campus_id.blank?
    end
  end

  def ancestry_consistency
    if school && school.organisation_id != organisation_id
      errors.add(:school_id, "must belong to the invitation organisation")
    end
    if campus && (campus.school_id != school_id || campus.organisation_id != organisation_id)
      errors.add(:campus_id, "must belong to the invitation school and organisation")
    end
  end
end