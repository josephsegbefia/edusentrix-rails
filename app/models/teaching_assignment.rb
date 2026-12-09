# frozen_string_literal: true

class TeachingAssignment < ApplicationRecord
  ROLES = %w[class_teacher subject_teacher both].freeze
  STATUSES = %w[active archived].freeze

  belongs_to :organisation
  belongs_to :school
  belongs_to :staff_member
  belongs_to :academic_year
  belongs_to :class_section, optional: true
  belongs_to :subject, optional: true

  validates :assignment_role, inclusion: { in: ROLES }
  validates :status, inclusion: { in: STATUSES }
  validate :target_present

  scope :active, -> { where(status: "active") }

  private

  def target_present
    return if class_section_id.present? || subject_id.present?
    errors.add(:base, "Assign a class, subject, or both")
  end
end
