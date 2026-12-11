# frozen_string_literal: true

module Timetable
  class LessonRequirement < ApplicationRecord
    self.table_name = "timetable_lesson_requirements"

    belongs_to :calendar, class_name: "Timetable::Calendar"
    belongs_to :class_section
    belongs_to :subject
    belongs_to :preferred_staff_member, class_name: "StaffMember", optional: true

    validates :lessons_per_week, numericality: { only_integer: true, greater_than: 0 }
    validate :subject_effectively_offered

    private

    def subject_effectively_offered
      return if calendar.blank? || class_section.blank? || subject.blank?

      effective = Academics::EffectiveSubjectOfferings.new(
        school: calendar.school,
        academic_year: calendar.academic_year,
        class_section: class_section
      )
      return if effective.include_subject?(subject_id)

      errors.add(:subject_id, "is not an effective offering for this class")
    end
  end
end
