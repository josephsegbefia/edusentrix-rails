# frozen_string_literal: true

module Scheduling
  # Shared half-open interval overlap detection for Core + Timetable.
  module IntervalConflict
    Conflict = Data.define(:code, :resource_type, :resource_id, :left, :right, :message)

    module_function

    def overlaps?(left_start, left_end, right_start, right_end)
      TimeMath.overlaps?(left_start, left_end, right_start, right_end)
    end

    # items: array of hashes with :id, :starts_at_local, :ends_at_local, and resource keys
    def detect(items, resource_keys: %i[teacher_id class_section_id room_id])
      conflicts = []
      grouped = Hash.new { |h, k| h[k] = [] }

      items.each do |item|
        resource_keys.each do |key|
          rid = item[key] || item[key.to_s]
          next if rid.blank?

          grouped[[ key, rid ]] << item
        end
      end

      grouped.each do |(key, rid), list|
        list.combination(2).each do |a, b|
          next unless same_day?(a, b)
          next unless overlaps?(
            a[:starts_at_local] || a["starts_at_local"],
            a[:ends_at_local] || a["ends_at_local"],
            b[:starts_at_local] || b["starts_at_local"],
            b[:ends_at_local] || b["ends_at_local"]
          )

          conflicts << Conflict.new(
            code: "resource_overlap",
            resource_type: key.to_s.sub(/_id\z/, ""),
            resource_id: rid,
            left: a,
            right: b,
            message: "#{key} #{rid} double-booked between overlapping intervals."
          )
        end
      end

      conflicts
    end

    def same_day?(a, b)
      day_a = a[:day_of_week] || a["day_of_week"] || a[:date] || a["date"]
      day_b = b[:day_of_week] || b["day_of_week"] || b[:date] || b["date"]
      return true if day_a.nil? || day_b.nil?

      day_a.to_s == day_b.to_s
    end
  end
end
