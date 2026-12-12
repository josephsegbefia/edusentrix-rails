# frozen_string_literal: true

module Timetable
  class Calendar < ApplicationRecord
    self.table_name = "timetable_calendars"

    STATUSES = %w[draft active archived].freeze

    belongs_to :organisation
    belongs_to :school
    belongs_to :campus, optional: true
    belongs_to :academic_year
    belongs_to :academic_period, optional: true
    has_many :time_slots, class_name: "Timetable::TimeSlot", dependent: :destroy, inverse_of: :calendar
    has_many :versions, class_name: "Timetable::Version", dependent: :restrict_with_exception, inverse_of: :calendar
    has_many :lesson_requirements, class_name: "Timetable::LessonRequirement", dependent: :destroy
    has_many :teacher_availabilities, class_name: "Timetable::TeacherAvailability", dependent: :destroy
    has_many :constraint_rules, class_name: "Timetable::ConstraintRule", dependent: :destroy
    has_many :generation_requests, class_name: "Timetable::GenerationRequest", dependent: :restrict_with_exception

    validates :name, :status, presence: true
    validates :status, inclusion: { in: STATUSES }
    validate :school_belongs_to_organisation
    validate :year_belongs_to_school
    validate :teaching_days_shape

    def teaching_day_labels
      Array(teaching_days).map { |d| Date::DAYNAMES[d.to_i] }
    end

    private

    def school_belongs_to_organisation
      return if school.blank? || organisation.blank?
      return if school.organisation_id == organisation_id

      errors.add(:school_id, "must belong to organisation")
    end

    def year_belongs_to_school
      return if academic_year.blank? || school.blank?
      return if academic_year.school_id == school_id

      errors.add(:academic_year_id, "must belong to school")
    end

    def teaching_days_shape
      days = Array(teaching_days).map(&:to_i)
      return if days.empty?

      unless days.all? { |d| d.between?(0, 6) }
        errors.add(:teaching_days, "must be integers 0–6")
      end
      errors.add(:teaching_days, "must be unique") if days.uniq.size != days.size
    end
  end
end
