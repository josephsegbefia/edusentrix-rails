# frozen_string_literal: true

class ClassSection < ApplicationRecord
  STATUSES = %w[active archived].freeze

  belongs_to :organisation
  belongs_to :school
  belongs_to :campus
  belongs_to :academic_year
  belongs_to :education_level
  belongs_to :class_teacher, class_name: "StaffMember", foreign_key: :class_teacher_staff_member_id, optional: true
  has_many :class_placements, dependent: :restrict_with_exception
  has_many :subject_offerings, dependent: :restrict_with_exception
  has_many :teaching_assignments, dependent: :restrict_with_exception

  validates :name, presence: true, uniqueness: { scope: %i[academic_year_id campus_id] }
  validates :status, inclusion: { in: STATUSES }
  validates :capacity, numericality: { greater_than: 0 }, allow_nil: true
  validate :campus_belongs_to_school

  scope :active, -> { where(status: "active") }

  private

  def campus_belongs_to_school
    return if campus.blank? || school.blank?
    errors.add(:campus_id, "must belong to this school") if campus.school_id != school_id
  end
end
