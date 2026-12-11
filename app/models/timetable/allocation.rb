# frozen_string_literal: true

module Timetable
  class Allocation < ApplicationRecord
    self.table_name = "timetable_allocations"

    belongs_to :version, class_name: "Timetable::Version", inverse_of: :allocations
    belongs_to :time_slot, class_name: "Timetable::TimeSlot"
    belongs_to :class_section
    belongs_to :subject
    belongs_to :staff_member, optional: true
    belongs_to :room, class_name: "Timetable::Room", optional: true

    validates :day_of_week, inclusion: { in: 0..6 }
    validates :source, inclusion: { in: %w[manual generated imported] }
    validate :time_slot_is_teaching

    private

    def time_slot_is_teaching
      return if time_slot.blank? || time_slot.teaching?

      errors.add(:time_slot_id, "cannot allocate teaching into non-teaching slots")
    end
  end
end
