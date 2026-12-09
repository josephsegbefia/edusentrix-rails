# frozen_string_literal: true

class SubjectOffering < ApplicationRecord
  STATUSES = %w[active archived].freeze

  belongs_to :organisation
  belongs_to :school
  belongs_to :subject
  belongs_to :academic_year
  belongs_to :education_level, optional: true
  belongs_to :class_section, optional: true

  validates :status, inclusion: { in: STATUSES }
  validate :scope_present

  scope :active, -> { where(status: "active") }

  private

  def scope_present
    return if education_level_id.present? || class_section_id.present?
    errors.add(:base, "Offer a subject to an education level or class")
  end
end
