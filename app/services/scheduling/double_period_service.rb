# frozen_string_literal: true

module Scheduling
  # Reusable adjacency / barrier math for occupying consecutive ordinary periods.
  #
  # SUPERSEDED for Core Daily Schedules write paths (ED2-07S-R2-H2 owner decision):
  # structural double/triple subject lessons belong to Timetable (ED2-07C / ED2-07D).
  # This service is retained as shared interval mathematics — not exposed by Core editor endpoints.
  class DoublePeriodService
    Result = Data.define(:intervals, :findings)

    def initialize(intervals)
      @intervals = intervals.map { |i| i.deep_symbolize_keys }
      @findings = []
    end

    def combine(period_units)
      units = Array(period_units).map(&:to_i).sort
      teaching = @intervals.select { |i| i[:classification] == "ordinary_teaching" }
      targets = units.map { |u| teaching.find { |i| i[:period_unit].to_i == u } }

      if targets.any?(&:nil?)
        @findings << Finding.new(code: "missing_period_unit", severity: "error", message: "One or more period units were not found.")
        return Result.new(intervals: @intervals, findings: @findings)
      end

      # Must be contiguous units with no protected barrier between first start and last end.
      first = targets.first
      last = targets.last
      span_start = first[:starts_at_local]
      span_end = last[:ends_at_local]

      barrier = @intervals.find do |i|
        next false if i[:classification] == "ordinary_teaching" && units.include?(i[:period_unit].to_i)
        next false unless SchedulingRoutineInterval::PROTECTED.include?(i[:classification]) || i[:classification] == "transition"

        TimeMath.overlaps?(span_start, span_end, i[:starts_at_local], i[:ends_at_local]) ||
          (TimeMath.parse_minutes(i[:starts_at_local]) > TimeMath.parse_minutes(span_start) &&
           TimeMath.parse_minutes(i[:ends_at_local]) < TimeMath.parse_minutes(span_end))
      end

      # Also reject if non-adjacent (gap that is not only transition minutes between them)
      sorted = targets.sort_by { |t| t[:period_unit].to_i }
      sorted.each_cons(2) do |a, b|
        unless TimeMath.adjacent?(a[:starts_at_local], a[:ends_at_local], b[:starts_at_local], b[:ends_at_local]) ||
               transition_only_between?(a, b)
          @findings << Finding.new(
            code: "non_adjacent_periods",
            severity: "error",
            message: "Periods #{a[:period_unit]} and #{b[:period_unit]} are not adjacent for combination.",
            details: { a: a[:period_unit], b: b[:period_unit] }
          )
          return Result.new(intervals: @intervals, findings: @findings)
        end
        if transition_only_between?(a, b) && !transition_allowed_to_absorb?(a, b)
          @findings << Finding.new(
            code: "transition_blocks_combine",
            severity: "error",
            message: "Required time between lessons prevents combining these periods.",
            details: { a: a[:period_unit], b: b[:period_unit] }
          )
          return Result.new(intervals: @intervals, findings: @findings)
        end
      end

      if barrier
        @findings << Finding.new(
          code: "protected_barrier",
          severity: "error",
          message: "Cannot combine across #{barrier[:label]} (#{barrier[:classification]}).",
          details: barrier.slice(:label, :classification, :starts_at_local, :ends_at_local)
        )
        return Result.new(intervals: @intervals, findings: @findings)
      end

      merged = {
        classification: "ordinary_teaching",
        label: "Periods #{units.first}–#{units.last}",
        starts_at_local: span_start,
        ends_at_local: span_end,
        duration_minutes: TimeMath.duration_minutes(span_start, span_end),
        placement_rule: "fixed",
        period_unit: units.first,
        merged_block: {
          "ordinary_units" => units,
          "instructional_minutes" => units.sum { |u| teaching.find { |i| i[:period_unit].to_i == u }[:duration_minutes].to_i },
          "combined" => true
        },
        provenance: "confirmed",
        position: first[:position]
      }

      others = @intervals.reject { |i| i[:classification] == "ordinary_teaching" && units.include?(i[:period_unit].to_i) }
      # Drop transitions absorbed between combined units
      others.reject! do |i|
        i[:classification] == "transition" &&
          TimeMath.parse_minutes(i[:starts_at_local]) >= TimeMath.parse_minutes(span_start) &&
          TimeMath.parse_minutes(i[:ends_at_local]) <= TimeMath.parse_minutes(span_end)
      end

      Result.new(intervals: (others + [ merged ]).sort_by { |i| i[:position] || TimeMath.parse_minutes(i[:starts_at_local]) }, findings: @findings)
    end

    def split(merged_period_unit)
      target = @intervals.find { |i| i[:period_unit].to_i == merged_period_unit.to_i && i.dig(:merged_block, "combined") }
      unless target
        @findings << Finding.new(code: "not_merged", severity: "error", message: "No combined block for that period unit.")
        return Result.new(intervals: @intervals, findings: @findings)
      end

      units = Array(target.dig(:merged_block, "ordinary_units")).map(&:to_i)
      per = (target.dig(:merged_block, "instructional_minutes").to_i / units.size)
      cursor = target[:starts_at_local]
      rebuilt = units.map.with_index do |u, idx|
        ends = TimeMath.add_minutes(cursor, per)
        row = {
          classification: "ordinary_teaching",
          label: "Period #{u}",
          starts_at_local: cursor,
          ends_at_local: ends,
          duration_minutes: per,
          placement_rule: "fixed",
          period_unit: u,
          merged_block: {},
          provenance: "confirmed",
          position: target[:position].to_i + idx
        }
        cursor = ends
        row
      end

      others = @intervals.reject { |i| i.equal?(target) || (i[:period_unit].to_i == merged_period_unit.to_i && i.dig(:merged_block, "combined")) }
      Result.new(intervals: (others + rebuilt).sort_by { |i| TimeMath.parse_minutes(i[:starts_at_local]) }, findings: @findings)
    end

    private

    def transition_only_between?(a, b)
      gap_start = a[:ends_at_local]
      gap_end = b[:starts_at_local]
      return false if TimeMath.parse_minutes(gap_end) <= TimeMath.parse_minutes(gap_start)

      between = @intervals.select do |i|
        TimeMath.parse_minutes(i[:starts_at_local]) >= TimeMath.parse_minutes(gap_start) &&
          TimeMath.parse_minutes(i[:ends_at_local]) <= TimeMath.parse_minutes(gap_end)
      end
      between.all? { |i| i[:classification] == "transition" } && between.any?
    end

    def transition_allowed_to_absorb?(_a, _b)
      # Default: required transitions must not be removed silently — reject combine across them.
      false
    end
  end
end
