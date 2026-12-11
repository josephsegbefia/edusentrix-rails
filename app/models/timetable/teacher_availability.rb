# frozen_string_literal: true

module Timetable
  class TeacherAvailability < ApplicationRecord
    self.table_name = "timetable_teacher_availabilities"

    belongs_to :calendar, class_name: "Timetable::Calendar"
    belongs_to :staff_member

    validates :day_of_week, inclusion: { in: 0..6 }
    validates :starts_at_local, :ends_at_local, presence: true
  end
end
