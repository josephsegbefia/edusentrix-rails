# frozen_string_literal: true

module Timetable
  # Optional structured scheduling catalogue entry (ED2-07S-02).
  #
  # Source-of-truth contract:
  # - source=manual: independently owned by the Timetable calendar; editable here.
  # - source=derived_from_routine: projection metadata only — Core routine intervals remain
  #   authoritative; do not treat this row as an independently editable competing definition.
  # Core routines are NOT automatically projected into TimeSlots.
  class TimeSlot < ApplicationRecord
    self.table_name = "timetable_time_slots"

    KINDS = %w[teaching break assembly other].freeze
    SOURCES = %w[manual derived_from_routine].freeze

    belongs_to :calendar, class_name: "Timetable::Calendar", inverse_of: :time_slots
    belongs_to :scheduling_routine, class_name: "SchedulingRoutine", optional: true

    validates :code, :label, :starts_at_local, :ends_at_local, presence: true
    validates :slot_kind, inclusion: { in: KINDS }
    validates :source, inclusion: { in: SOURCES }
    validates :duration_minutes, numericality: { only_integer: true, greater_than: 0 }
    validate :valid_time_range
    validate :duration_matches_clock
    validate :derived_requires_routine

    def teaching?
      slot_kind == "teaching"
    end

    def derived?
      source == "derived_from_routine"
    end

    def independently_editable?
      source == "manual"
    end

    private

    def valid_time_range
      unless Scheduling::TimeMath.valid_hhmm?(starts_at_local.to_s) && Scheduling::TimeMath.valid_hhmm?(ends_at_local.to_s)
        errors.add(:base, "times must be HH:MM")
        return
      end
      begin
        Scheduling::TimeMath.half_open(starts_at_local, ends_at_local)
      rescue ArgumentError
        errors.add(:base, "end must be after start")
      end
    end

    def duration_matches_clock
      return unless Scheduling::TimeMath.valid_hhmm?(starts_at_local.to_s) && Scheduling::TimeMath.valid_hhmm?(ends_at_local.to_s)

      expected = Scheduling::TimeMath.duration_minutes(starts_at_local, ends_at_local)
      errors.add(:duration_minutes, "must equal clock span (#{expected})") if duration_minutes != expected
    rescue ArgumentError
      # valid_time_range already reports
    end

    def derived_requires_routine
      return unless derived?
      return if scheduling_routine_id.present?

      errors.add(:scheduling_routine_id, "required when source is derived_from_routine")
    end
  end
end
