# frozen_string_literal: true

module Timetable
  class TimeSlot < ApplicationRecord
    self.table_name = "timetable_time_slots"

    KINDS = %w[teaching break assembly other].freeze
    HHMM = /\A([01]\d|2[0-3]):[0-5]\d\z/

    belongs_to :calendar, class_name: "Timetable::Calendar", inverse_of: :time_slots

    validates :code, :label, :starts_at_local, :ends_at_local, presence: true
    validates :slot_kind, inclusion: { in: KINDS }
    validates :duration_minutes, numericality: { only_integer: true, greater_than: 0 }
    validate :valid_time_range

    def teaching?
      slot_kind == "teaching"
    end

    private

    def valid_time_range
      unless starts_at_local.to_s.match?(HHMM) && ends_at_local.to_s.match?(HHMM)
        errors.add(:base, "times must be HH:MM")
        return
      end
      start_m = minutes(starts_at_local)
      end_m = minutes(ends_at_local)
      errors.add(:base, "end must be after start") if end_m <= start_m
    end

    def minutes(hhmm)
      h, m = hhmm.split(":").map(&:to_i)
      h * 60 + m
    end
  end
end
