# frozen_string_literal: true

module Timetable
  # Detects hard conflicts for a timetable version. Soft scoring belongs to the
  # future generation engine; hard conflicts always block publish.
  class ConflictDetector
    Result = Data.define(:conflicts, :hard_count, :soft_count)

    def initialize(version:)
      @version = version
    end

    def call
      found = []
      allocations = @version.allocations.includes(:time_slot, :staff_member, :room, :class_section).to_a

      found.concat(double_bookings(allocations, :staff_member_id, "teacher_double_booking", "Teacher double-booked"))
      found.concat(double_bookings(allocations, :class_section_id, "class_double_booking", "Class double-booked"))
      found.concat(double_bookings(allocations, :room_id, "room_double_booking", "Room double-booked"))
      found.concat(non_teaching_violations(allocations))

      Result.new(found, found.count { |c| c[:severity] == "hard" }, found.count { |c| c[:severity] == "soft" })
    end

    def persist!
      result = call
      @version.conflicts.where(status: "open").delete_all
      result.conflicts.each do |row|
        @version.conflicts.create!(
          code: row[:code],
          severity: row[:severity],
          status: "open",
          message: row[:message],
          allocation_ids: row[:allocation_ids],
          metadata: row[:metadata]
        )
      end
      result
    end

    private

    def double_bookings(allocations, attr, code, label)
      groups = allocations.group_by { |a| [ a.day_of_week, a.time_slot_id, a.public_send(attr) ] }
      groups.filter_map do |(day, slot_id, key), rows|
        next if key.blank?
        next unless rows.size > 1

        {
          code: code,
          severity: "hard",
          message: "#{label} on day #{day} slot #{slot_id}",
          allocation_ids: rows.map(&:id),
          metadata: { day_of_week: day, time_slot_id: slot_id, key: key }
        }
      end
    end

    def non_teaching_violations(allocations)
      allocations.filter_map do |allocation|
        next if allocation.time_slot.teaching?

        {
          code: "protected_non_teaching",
          severity: "hard",
          message: "Teaching allocation in non-teaching slot",
          allocation_ids: [ allocation.id ],
          metadata: { time_slot_id: allocation.time_slot_id }
        }
      end
    end
  end
end
