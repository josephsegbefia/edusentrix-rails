# frozen_string_literal: true

module Scheduling
  # Deterministic structured / flexible day composition (ED2-07S-02).
  # Preview-safe: does not mutate records unless persist: true.
  class DayComposer
    Result = Data.define(:intervals, :findings, :free_time, :teaching_blocks)

    Input = Data.define(
      :approach, :opens_at, :closes_at, :teaching_starts_at, :teaching_ends_at,
      :ordinary_lesson_minutes, :transition_minutes, :desired_period_count,
      :fixed_activities, :relative_activities, :flexible_windows
    ) do
      def initialize(
        approach: "structured",
        opens_at: nil, closes_at: nil,
        teaching_starts_at:, teaching_ends_at: nil,
        ordinary_lesson_minutes: 40,
        transition_minutes: 0,
        desired_period_count: nil,
        fixed_activities: [],
        relative_activities: [],
        flexible_windows: []
      )
        super
      end
    end

    def initialize(input)
      @input = input.is_a?(Input) ? input : Input.new(**input)
      @findings = []
    end

    def call
      case @input.approach
      when "flexible" then compose_flexible
      else compose_structured
      end
    end

    private

    def compose_structured
      start = @input.teaching_starts_at
      lesson = @input.ordinary_lesson_minutes.to_i
      transition = @input.transition_minutes.to_i
      raise ArgumentError, "ordinary_lesson_minutes must be positive" if lesson <= 0

      fixed = normalize_fixed(@input.fixed_activities)
      relative = Array(@input.relative_activities)

      # First pass: place periods until teaching end or desired count, inserting relative after N.
      periods = []
      cursor = start
      period_n = 0
      max_periods = @input.desired_period_count || 40

      while period_n < max_periods
        period_end = TimeMath.add_minutes(cursor, lesson)
        if @input.teaching_ends_at.present? && TimeMath.parse_minutes(period_end) > TimeMath.parse_minutes(@input.teaching_ends_at)
          if @input.desired_period_count.present? && period_n < @input.desired_period_count
            @findings << Finding.new(
              code: "incompatible_period_count_and_end",
              severity: "error",
              message: "Desired period count cannot fit before teaching end time without changing confirmed values.",
              details: {
                desired_period_count: @input.desired_period_count,
                completed_periods: period_n,
                teaching_ends_at: @input.teaching_ends_at,
                ordinary_lesson_minutes: lesson
              }
            )
          end
          break
        end

        # Skip / respect fixed activities that occupy this span
        blocking = fixed.find { |f| TimeMath.overlaps?(cursor, period_end, f[:starts_at], f[:ends_at]) }
        if blocking
          cursor = blocking[:ends_at]
          cursor = TimeMath.add_minutes(cursor, transition) if transition.positive?
          next
        end

        period_n += 1
        periods << {
          classification: "ordinary_teaching",
          label: "Period #{period_n}",
          starts_at_local: cursor,
          ends_at_local: period_end,
          duration_minutes: lesson,
          placement_rule: "fixed",
          period_unit: period_n,
          provenance: "derived"
        }

        # Relative activities after this period
        relative.select { |r| r[:after_period].to_i == period_n }.each do |rel|
          rel_start = period_end
          rel_end = TimeMath.add_minutes(rel_start, rel[:duration_minutes].to_i)
          periods << {
            classification: rel[:classification] || "break",
            label: rel[:label] || "Activity",
            starts_at_local: rel_start,
            ends_at_local: rel_end,
            duration_minutes: rel[:duration_minutes].to_i,
            placement_rule: "relative_after_period",
            placement_payload: { "after_period" => period_n },
            provenance: "derived"
          }
          period_end = rel_end
        end

        cursor = period_end
        cursor = TimeMath.add_minutes(cursor, transition) if transition.positive? && !relative.any? { |r| r[:after_period].to_i == period_n }
        break if @input.desired_period_count.present? && period_n >= @input.desired_period_count
        # Without an explicit end time or desired count, do not invent a day of periods.
        if @input.teaching_ends_at.blank? && @input.desired_period_count.blank?
          @findings << Finding.new(
            code: "incomplete_teaching_window",
            severity: "info",
            message: "Add a lesson finish time or number of periods to calculate the school day.",
            details: {}
          ) if period_n.zero?
          break
        end
      end

      intervals = (fixed.map { |f| fixed_to_interval(f) } + periods).sort_by { |i| TimeMath.parse_minutes(i[:starts_at_local]) }
      intervals = renumber_positions(intervals)
      validate_overlaps!(intervals)

      window_start = @input.opens_at || @input.teaching_starts_at
      window_end = @input.closes_at || @input.teaching_ends_at || intervals.map { |i| i[:ends_at_local] }.max
      occupied = intervals.reject { |i| i[:classification] == "unallocated" }
                         .map { |i| [ i[:starts_at_local], i[:ends_at_local] ] }
      free = TimeMath.remaining(window_start, window_end, occupied).map do |s, e|
        {
          classification: "unallocated",
          label: "Free time",
          starts_at_local: s,
          ends_at_local: e,
          duration_minutes: TimeMath.duration_minutes(s, e),
          placement_rule: "fixed",
          provenance: "derived"
        }
      end

      Result.new(
        intervals: intervals,
        findings: @findings,
        free_time: free,
        teaching_blocks: intervals.select { |i| i[:classification] == "ordinary_teaching" }
      )
    end

    def compose_flexible
      windows = Array(@input.flexible_windows)
      if windows.empty? && @input.teaching_starts_at.present? && @input.teaching_ends_at.present?
        windows = [ {
          starts_at: @input.teaching_starts_at,
          ends_at: @input.teaching_ends_at,
          label: "Teaching window"
        } ]
      end

      fixed = normalize_fixed(@input.fixed_activities)
      intervals = []
      windows.each_with_index do |w, idx|
        intervals << {
          classification: "flexible_teaching",
          label: w[:label] || "Flexible teaching #{idx + 1}",
          starts_at_local: w[:starts_at],
          ends_at_local: w[:ends_at],
          duration_minutes: TimeMath.duration_minutes(w[:starts_at], w[:ends_at]),
          placement_rule: "flexible_window",
          provenance: "confirmed"
        }
      end
      intervals.concat(fixed.map { |f| fixed_to_interval(f) })
      intervals = renumber_positions(intervals.sort_by { |i| TimeMath.parse_minutes(i[:starts_at_local]) })
      validate_protected_inside_windows!(intervals)
      validate_overlaps!(intervals)

      Result.new(intervals: intervals, findings: @findings, free_time: [], teaching_blocks: intervals.select { |i| i[:classification] == "flexible_teaching" })
    end

    def normalize_fixed(list)
      Array(list).map do |a|
        {
          starts_at: a[:starts_at] || a[:starts_at_local],
          ends_at: a[:ends_at] || a[:ends_at_local],
          classification: a[:classification] || "break",
          label: a[:label] || "Fixed activity",
          duration_minutes: a[:duration_minutes] || TimeMath.duration_minutes(
            a[:starts_at] || a[:starts_at_local],
            a[:ends_at] || a[:ends_at_local]
          )
        }
      end
    end

    def fixed_to_interval(f)
      {
        classification: f[:classification],
        label: f[:label],
        starts_at_local: f[:starts_at],
        ends_at_local: f[:ends_at],
        duration_minutes: f[:duration_minutes],
        placement_rule: "fixed",
        provenance: "confirmed"
      }
    end

    def renumber_positions(intervals)
      intervals.each_with_index { |i, idx| i[:position] = idx }
    end

    def validate_overlaps!(intervals)
      intervals.combination(2).each do |a, b|
        next unless TimeMath.overlaps?(a[:starts_at_local], a[:ends_at_local], b[:starts_at_local], b[:ends_at_local])

        @findings << Finding.new(
          code: "overlapping_intervals",
          severity: "error",
          message: "#{a[:label]} overlaps #{b[:label]}.",
          details: { a: a.slice(:label, :starts_at_local, :ends_at_local), b: b.slice(:label, :starts_at_local, :ends_at_local) }
        )
      end
    end

    def validate_protected_inside_windows!(intervals)
      windows = intervals.select { |i| i[:classification] == "flexible_teaching" }
      protected = intervals.select { |i| SchedulingRoutineInterval::PROTECTED.include?(i[:classification]) }
      protected.each do |p|
        covered = windows.any? { |w|
          TimeMath.parse_minutes(p[:starts_at_local]) >= TimeMath.parse_minutes(w[:starts_at_local]) &&
            TimeMath.parse_minutes(p[:ends_at_local]) <= TimeMath.parse_minutes(w[:ends_at_local])
        }
        # Protected may sit between windows; warn only if completely outside school day span.
        next if covered || windows.empty?

        @findings << Finding.new(
          code: "protected_outside_teaching_window",
          severity: "warning",
          message: "#{p[:label]} sits outside flexible teaching windows.",
          details: p.slice(:label, :starts_at_local, :ends_at_local)
        )
      end
    end
  end
end
