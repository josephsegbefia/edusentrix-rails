# frozen_string_literal: true

require "zlib"

module Timetable
  # Atomic placement with deterministic lock ordering (ED2-07S-02).
  # Two concurrent placements that conflict must not both commit.
  #
  # Integrity strategy:
  # - Transaction + row locks on existing same-day resource allocations (sorted ids)
  # - Transaction-scoped pg_advisory_xact_lock on a CRC of resource identities
  # - Post-insert ConflictDetector; rollback on hard conflicts
  # Limitations: advisory locks are DB-local; multi-primary deployments need a shared lock manager.
  class AllocationPlacer
    class ConflictError < StandardError
      attr_reader :conflicts

      def initialize(message, conflicts: [])
        super(message)
        @conflicts = conflicts
      end
    end

    class StaleVersion < StandardError; end

    def initialize(version:, actor: nil)
      @version = version
      @actor = actor
    end

    def place!(attrs)
      Timetable::Allocation.transaction do
        version = Timetable::Version.lock.find(@version.id)
        raise StaleVersion, "version is not editable" unless version.status.in?(%w[draft validated])

        starts = attrs[:starts_at_local] || attrs["starts_at_local"]
        ends = attrs[:ends_at_local] || attrs["ends_at_local"]
        day = attrs[:day_of_week] || attrs["day_of_week"]
        slot = attrs[:time_slot] || (attrs[:time_slot_id] && Timetable::TimeSlot.find(attrs[:time_slot_id]))

        if slot && (starts.blank? || ends.blank?)
          starts = slot.starts_at_local
          ends = slot.ends_at_local
        end

        duration = attrs[:duration_minutes] || Scheduling::TimeMath.duration_minutes(starts, ends)

        lock_resources!(
          day: day,
          staff_member_id: attrs[:staff_member_id] || attrs["staff_member_id"],
          class_section_id: attrs[:class_section_id] || attrs["class_section_id"],
          room_id: attrs[:room_id] || attrs["room_id"],
          starts_at_local: starts,
          ends_at_local: ends
        )

        allocation = version.allocations.build(
          time_slot: slot,
          class_section_id: attrs[:class_section_id] || attrs["class_section_id"],
          subject_id: attrs[:subject_id] || attrs["subject_id"],
          staff_member_id: attrs[:staff_member_id] || attrs["staff_member_id"],
          room_id: attrs[:room_id] || attrs["room_id"],
          day_of_week: day,
          starts_at_local: starts,
          ends_at_local: ends,
          duration_minutes: duration,
          source: attrs[:source] || attrs["source"] || "manual",
          metadata: attrs[:metadata] || attrs["metadata"] || {}
        )
        allocation.save!

        detector = ConflictDetector.new(version: version)
        result = detector.call
        hard = result.conflicts.select { |c| c[:severity] == "hard" && Array(c[:allocation_ids]).include?(allocation.id) }
        if hard.any?
          raise ConflictError.new("placement conflicts with existing allocations", conflicts: hard)
        end

        allocation
      end
    end

    private

    # Lock overlapping candidate rows in deterministic order to serialize writers.
    def lock_resources!(day:, staff_member_id:, class_section_id:, room_id:, starts_at_local:, ends_at_local:)
      scope = Timetable::Allocation.where(version_id: @version.id, day_of_week: day)
      ids = []
      ids.concat(scope.where(staff_member_id: staff_member_id).pluck(:id)) if staff_member_id.present?
      ids.concat(scope.where(class_section_id: class_section_id).pluck(:id)) if class_section_id.present?
      ids.concat(scope.where(room_id: room_id).pluck(:id)) if room_id.present?
      Timetable::Allocation.where(id: ids.uniq.sort).lock.load

      # Advisory lock key from sorted resource identities + day
      key = [
        @version.id,
        day,
        staff_member_id,
        class_section_id,
        room_id,
        starts_at_local,
        ends_at_local
      ].map(&:to_s).join("|")
      digest = Integer(Zlib.crc32(key))
      ActiveRecord::Base.connection.select_value(
        ActiveRecord::Base.sanitize_sql_array([ "SELECT pg_advisory_xact_lock(?)::text", digest ])
      )
    end
  end
end
