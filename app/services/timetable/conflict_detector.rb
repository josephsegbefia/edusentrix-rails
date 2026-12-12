# frozen_string_literal: true

module Timetable
  # Hard conflicts via actual-time half-open interval overlap (ED2-07S-02).
  # Different period/time_slot identifiers never bypass clock-time detection.
  # Soft scoring belongs to ED2-07C.
  class ConflictDetector
    Result = Data.define(:conflicts, :hard_count, :soft_count)

    def initialize(version:, peer_versions: nil)
      @version = version
      @peer_versions = peer_versions
    end

    def call
      found = []
      allocations = load_comparable_allocations

      found.concat(resource_overlaps(allocations, :staff_member_id, "teacher_double_booking", "Teacher double-booked"))
      found.concat(resource_overlaps(allocations, :class_section_id, "class_double_booking", "Class double-booked"))
      found.concat(resource_overlaps(allocations, :room_id, "room_double_booking", "Room double-booked"))
      found.concat(non_teaching_violations(allocations.select { |a| a.version_id == @version.id }))
      found.concat(protected_routine_overlaps(allocations.select { |a| a.version_id == @version.id }))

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

    def load_comparable_allocations
      own = @version.allocations.includes(:time_slot, :staff_member, :room, :class_section).to_a
      peers = simultaneously_effective_peer_allocations
      own + peers
    end

    # Alternative drafts of the same calendar are mutually exclusive — do not cross-conflict.
    # Distinct calendars that are simultaneously active for the same school/resources do conflict.
    def simultaneously_effective_peer_allocations
      return @peer_versions.flat_map { |v| v.allocations.includes(:time_slot).to_a } if @peer_versions

      return [] unless @version.status.in?(%w[published active])

      Timetable::Version
        .joins(:calendar)
        .where(timetable_calendars: { school_id: @version.school_id, status: "active" })
        .where(status: %w[published active])
        .where.not(id: @version.id)
        .where.not(calendar_id: @version.calendar_id)
        .includes(allocations: :time_slot)
        .flat_map(&:allocations)
    end

    def resource_overlaps(allocations, attr, code, label)
      by_resource = allocations.group_by { |a| [ a.day_of_week, a.public_send(attr) ] }
      conflicts = []
      by_resource.each do |(day, key), rows|
        next if key.blank?

        rows.combination(2).each do |a, b|
          next unless Scheduling::TimeMath.overlaps?(a.starts_at_local, a.ends_at_local, b.starts_at_local, b.ends_at_local)

          conflicts << {
            code: code,
            severity: "hard",
            message: "#{label} on day #{day} between #{a.starts_at_local}–#{a.ends_at_local} and #{b.starts_at_local}–#{b.ends_at_local}",
            allocation_ids: [ a.id, b.id ].compact,
            metadata: {
              day_of_week: day,
              resource_id: key,
              left: { id: a.id, starts_at_local: a.starts_at_local, ends_at_local: a.ends_at_local, time_slot_id: a.time_slot_id },
              right: { id: b.id, starts_at_local: b.starts_at_local, ends_at_local: b.ends_at_local, time_slot_id: b.time_slot_id }
            }
          }
        end
      end
      conflicts
    end

    def non_teaching_violations(allocations)
      allocations.filter_map do |allocation|
        next if allocation.time_slot.blank?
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

    def protected_routine_overlaps(allocations)
      # Optional: when school has active routines with protected intervals for the day,
      # flag teaching that overlaps protected Core activities for the class context.
      school = @version.school
      return [] unless school

      assignments = SchedulingRoutineAssignment.active.for_school(school).includes(routine: :intervals)
      return [] if assignments.empty?

      conflicts = []
      allocations.each do |allocation|
        klass = allocation.class_section
        ctx_assignments = assignments.select { |a| a.covers_weekday?(allocation.day_of_week) }
        ctx_assignments.select! do |a|
          (a.class_section_id.blank? || a.class_section_id == klass.id) &&
            (a.campus_id.blank? || a.campus_id == klass.campus_id) &&
            (a.education_level_id.blank? || a.education_level_id == klass.education_level_id) &&
            a.routine&.status == "active"
        end
        next if ctx_assignments.size != 1

        protected = ctx_assignments.first.routine.intervals.select(&:protected?)
        protected.each do |interval|
          next if interval.starts_at_local.blank? || interval.ends_at_local.blank?
          next unless Scheduling::TimeMath.overlaps?(
            allocation.starts_at_local, allocation.ends_at_local,
            interval.starts_at_local, interval.ends_at_local
          )

          conflicts << {
            code: "protected_activity_overlap",
            severity: "hard",
            message: "Allocation overlaps protected #{interval.label}",
            allocation_ids: [ allocation.id ],
            metadata: {
              interval_id: interval.id,
              classification: interval.classification,
              starts_at_local: interval.starts_at_local,
              ends_at_local: interval.ends_at_local
            }
          }
        end
      end
      conflicts
    end
  end
end
