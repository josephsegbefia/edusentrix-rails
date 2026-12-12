# frozen_string_literal: true

module Timetable
  class TeacherAvailability < ApplicationRecord
    self.table_name = "timetable_teacher_availabilities"

    belongs_to :calendar, class_name: "Timetable::Calendar"
    belongs_to :staff_member

    HHMM = /\A([01]\d|2[0-3]):[0-5]\d\z/

    validates :day_of_week, inclusion: { in: 0..6 }
    validates :starts_at_local, :ends_at_local, presence: true
    validate :valid_time_range

    private

    def valid_time_range
      unless starts_at_local.to_s.match?(HHMM) && ends_at_local.to_s.match?(HHMM)
        errors.add(:base, "times must be HH:MM")
        return
      end
      start_m, end_m = [ starts_at_local, ends_at_local ].map do |hhmm|
        h, m = hhmm.split(":").map(&:to_i)
        h * 60 + m
      end
      errors.add(:base, "end must be after start") if end_m <= start_m
    end
  end
end

