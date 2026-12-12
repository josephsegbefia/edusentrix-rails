# frozen_string_literal: true

module Timetable
  # Authoritative placement uses actual start/end times (ED2-07S-02).
  # time_slot_id is optional — required only for structured catalogue-linked placements.
  class Allocation < ApplicationRecord
    self.table_name = "timetable_allocations"

    belongs_to :version, class_name: "Timetable::Version", inverse_of: :allocations
    belongs_to :time_slot, class_name: "Timetable::TimeSlot", optional: true
    belongs_to :class_section
    belongs_to :subject
    belongs_to :staff_member, optional: true
    belongs_to :room, class_name: "Timetable::Room", optional: true

    validates :day_of_week, inclusion: { in: 0..6 }
    validates :source, inclusion: { in: %w[manual generated imported] }
    validates :starts_at_local, :ends_at_local, :duration_minutes, presence: true
    validate :clock_times_valid
    validate :duration_consistent
    validate :time_slot_consistency
    validate :time_slot_is_teaching
    before_validation :derive_times_from_slot, on: :create

    def half_open_range
      Scheduling::TimeMath.half_open(starts_at_local, ends_at_local)
    end

    private

    def derive_times_from_slot
      return if starts_at_local.present? && ends_at_local.present?
      return if time_slot.blank?

      self.starts_at_local ||= time_slot.starts_at_local
      self.ends_at_local ||= time_slot.ends_at_local
      self.duration_minutes ||= time_slot.duration_minutes
    end

    def clock_times_valid
      unless Scheduling::TimeMath.valid_hhmm?(starts_at_local.to_s) && Scheduling::TimeMath.valid_hhmm?(ends_at_local.to_s)
        errors.add(:base, "allocation times must be HH:MM")
        return
      end
      begin
        Scheduling::TimeMath.half_open(starts_at_local, ends_at_local)
      rescue ArgumentError => e
        errors.add(:base, e.message)
      end
    end

    def duration_consistent
      return if starts_at_local.blank? || ends_at_local.blank? || duration_minutes.blank?
      return unless Scheduling::TimeMath.valid_hhmm?(starts_at_local) && Scheduling::TimeMath.valid_hhmm?(ends_at_local)

      expected = Scheduling::TimeMath.duration_minutes(starts_at_local, ends_at_local)
      errors.add(:duration_minutes, "must equal clock span (#{expected})") if duration_minutes != expected
    end

    def time_slot_consistency
      return if time_slot.blank?
      return if starts_at_local.blank? || ends_at_local.blank?

      if time_slot.starts_at_local != starts_at_local || time_slot.ends_at_local != ends_at_local
        errors.add(:time_slot_id, "clock times must match the referenced structured period")
      end
    end

    def time_slot_is_teaching
      return if time_slot.blank? || time_slot.teaching?

      errors.add(:time_slot_id, "cannot allocate teaching into non-teaching slots")
    end
  end
end
