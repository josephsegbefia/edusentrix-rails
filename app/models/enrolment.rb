# frozen_string_literal: true

class Enrolment < ApplicationRecord
  STATUSES = %w[active completed transferred withdrawn archived].freeze

  belongs_to :organisation
  belongs_to :school
  belongs_to :campus
  belongs_to :student
  belongs_to :academic_year
  has_many :class_placements, dependent: :restrict_with_exception

  validates :status, inclusion: { in: STATUSES }
  validates :enrolled_on, presence: true
  validate :one_active_per_year

  scope :active, -> { where(status: "active") }

  def current_placement
    class_placements.find_by(status: "current")
  end

  private

  def one_active_per_year
    return unless status == "active"
    clash = Enrolment.where(student_id: student_id, academic_year_id: academic_year_id, status: "active")
    clash = clash.where.not(id: id) if persisted?
    errors.add(:base, "Student already has an active enrolment for this academic year") if clash.exists?
  end
end
