# frozen_string_literal: true

# Applicability of a routine to campus / level / class / weekdays (ED2-07S-02).
class SchedulingRoutineAssignment < ApplicationRecord
  self.table_name = "scheduling_routine_assignments"

  STATUSES = %w[active archived].freeze

  belongs_to :routine, class_name: "SchedulingRoutine", inverse_of: :assignments
  belongs_to :organisation
  belongs_to :school
  belongs_to :campus, optional: true
  belongs_to :education_level, optional: true
  belongs_to :class_section, optional: true

  validates :status, inclusion: { in: STATUSES }
  validates :weekdays, presence: true
  validate :weekdays_valid
  validate :effective_dates_ordered
  validate :tenant_consistency

  scope :active, -> { where(status: "active") }
  scope :for_school, ->(school) { where(school_id: school.id) }

  def covers_weekday?(weekday)
    Array(weekdays).map(&:to_i).include?(weekday.to_i)
  end

  def covers_date?(date)
    return false if effective_from.present? && date < effective_from
    return false if effective_to.present? && date > effective_to

    true
  end

  private

  def weekdays_valid
    days = Array(weekdays).map(&:to_i)
    unless days.any? && days.all? { |d| (0..6).cover?(d) }
      errors.add(:weekdays, "must be integers 0–6 (Sun–Sat)")
    end
  end

  def effective_dates_ordered
    return if effective_from.blank? || effective_to.blank?
    return if effective_from <= effective_to

    errors.add(:effective_to, "must be on or after effective_from")
  end

  def tenant_consistency
    errors.add(:organisation_id, "must match routine") if routine && organisation_id != routine.organisation_id
    errors.add(:school_id, "must match routine") if routine && school_id != routine.school_id
    if campus && campus.school_id != school_id
      errors.add(:campus_id, "must belong to school")
    end
    if education_level && education_level.school_id != school_id
      errors.add(:education_level_id, "must belong to school")
    end
    if class_section && class_section.school_id != school_id
      errors.add(:class_section_id, "must belong to school")
    end
  end
end
