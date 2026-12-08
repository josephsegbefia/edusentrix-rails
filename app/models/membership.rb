# frozen_string_literal: true

class Membership < ApplicationRecord
  SCOPE_TYPES = %w[organisation school campus].freeze
  STATUSES = %w[active invited suspended revoked].freeze

  belongs_to :user, inverse_of: :memberships
  belongs_to :organisation, inverse_of: :memberships
  belongs_to :school, optional: true, inverse_of: :memberships
  belongs_to :campus, optional: true, inverse_of: :memberships
  has_many :role_assignments, dependent: :destroy, inverse_of: :membership
  has_many :permission_overrides, dependent: :destroy, inverse_of: :membership
  has_many :auth_sessions, dependent: :nullify, inverse_of: :membership

  validates :scope_type, inclusion: { in: SCOPE_TYPES }
  validates :status, inclusion: { in: STATUSES }
  validate :scope_shape_consistency
  validate :ancestry_consistency

  before_validation :normalize_scope_shape

  scope :active, -> { where(status: "active") }
  scope :operational, -> { where(status: %w[active invited]) }

  def active?
    status == "active"
  end

  def invited?
    status == "invited"
  end

  def suspended?
    status == "suspended"
  end

  def revoked?
    status == "revoked"
  end

  def suspend!
    update!(status: "suspended", suspended_at: Time.current)
    record_security_audit!("membership.suspend")
  end

  def revoke!
    update!(status: "revoked", revoked_at: Time.current)
    record_security_audit!("membership.revoke")
  end

  def activate!
    update!(status: "active", activated_at: Time.current, suspended_at: nil, revoked_at: nil)
    record_security_audit!("membership.activate")
  end


  def covers_organisation?(organisation_id)
    self.organisation_id == organisation_id
  end

  def covers_school?(school_id)
    return false unless covers_organisation?(School.find_by(id: school_id)&.organisation_id)
    return true if scope_type == "organisation"
    self.school_id == school_id
  end

  private

  def normalize_scope_shape
    case scope_type
    when "organisation"
      self.school_id = nil
      self.campus_id = nil
    when "school"
      self.campus_id = nil
      self.organisation_id = school.organisation_id if school
    when "campus"
      if campus
        self.school_id = campus.school_id
        self.organisation_id = campus.organisation_id
      end
    end
  end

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
      errors.add(:school_id, "must belong to the membership organisation")
    end
    if campus && (campus.school_id != school_id || campus.organisation_id != organisation_id)
      errors.add(:campus_id, "must belong to the membership school and organisation")
    end
  end

  def record_security_audit!(action)
    Audit::Recorder.new.record!(
      action: action,
      resource: self,
      organisation: organisation,
      school: school,
      campus: campus,
      metadata: { "membership_status" => status, "scope_type" => scope_type }
    )
  rescue StandardError => e
    Rails.logger.error("[audit] membership audit failed action=#{action} error=#{e.class}: #{e.message}")
  end
end

