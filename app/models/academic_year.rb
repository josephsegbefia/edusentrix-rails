# frozen_string_literal: true

class AcademicYear < ApplicationRecord
  STATUSES = %w[draft active archived].freeze

  belongs_to :organisation
  belongs_to :school
  has_many :academic_periods, dependent: :restrict_with_exception
  has_many :class_sections, dependent: :restrict_with_exception
  has_many :enrolments, dependent: :restrict_with_exception
  has_many :subject_offerings, dependent: :restrict_with_exception
  has_many :teaching_assignments, dependent: :restrict_with_exception

  validates :name, presence: true, uniqueness: { scope: :school_id }
  validates :starts_on, :ends_on, presence: true
  validates :status, inclusion: { in: STATUSES }
  validate :ends_on_after_starts_on

  scope :active, -> { where(status: "active") }
  scope :for_school, ->(school_id) { where(school_id: school_id) }

  private

  def ends_on_after_starts_on
    return if starts_on.blank? || ends_on.blank?
    errors.add(:ends_on, "must be on or after the start date") if ends_on < starts_on
  end
end
