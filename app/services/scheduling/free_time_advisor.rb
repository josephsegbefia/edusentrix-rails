# frozen_string_literal: true

module Scheduling
  # Deterministic remaining-time recommendations. Never auto-applies changes.
  class FreeTimeAdvisor
    Result = Data.define(:free_intervals, :suggestions, :findings)

    def initialize(intervals:, opens_at:, closes_at:, ordinary_lesson_minutes: 40, transition_minutes: 0)
      @intervals = intervals
      @opens_at = opens_at
      @closes_at = closes_at
      @ordinary = ordinary_lesson_minutes.to_i
      @transition = transition_minutes.to_i
      @findings = []
    end

    def call
      occupied = @intervals.reject { |i| i[:classification].to_s.in?(%w[unallocated unknown]) }
                           .map { |i| [ i[:starts_at_local] || i["starts_at_local"], i[:ends_at_local] || i["ends_at_local"] ] }
                           .select { |s, e|
                             s.present? && e.present? &&
                               TimeMath.valid_hhmm?(s.to_s) && TimeMath.valid_hhmm?(e.to_s) &&
                               TimeMath.parse_minutes(e.to_s) > TimeMath.parse_minutes(s.to_s)
                           }
      free = TimeMath.remaining(@opens_at, @closes_at, occupied).map do |s, e|
        {
          classification: "unallocated",
          label: "Free time",
          starts_at_local: s,
          ends_at_local: e,
          duration_minutes: TimeMath.duration_minutes(s, e),
          kind: classify_gap(s, e)
        }
      end

      suggestions = free.flat_map { |gap| suggestions_for(gap) }
      Result.new(free_intervals: free, suggestions: suggestions, findings: @findings)
    end

    private

    def classify_gap(starts, ends)
      minutes = TimeMath.duration_minutes(starts, ends)
      return "transition_reserve" if @transition.positive? && minutes <= @transition
      return "short_fragment" if @ordinary.positive? && minutes < @ordinary

      "genuine_free"
    end

    def suggestions_for(gap)
      list = []
      minutes = gap[:duration_minutes]
      list << Finding.new(
        code: "keep_free_time",
        severity: "suggestion",
        message: "Keep #{gap[:starts_at_local]}–#{gap[:ends_at_local]} as free time.",
        details: gap
      )
      if minutes >= 15
        list << Finding.new(
          code: "add_activity",
          severity: "suggestion",
          message: "Add a custom activity in the #{minutes}-minute gap.",
          details: gap.merge(suggested_duration: minutes)
        )
      end
      if @ordinary.positive? && minutes >= (@ordinary / 2) && minutes < @ordinary
        list << Finding.new(
          code: "add_shorter_period",
          severity: "suggestion",
          message: "Add a shorter teaching period of #{minutes} minutes.",
          details: gap.merge(suggested_duration: minutes)
        )
      end
      if gap[:kind] == "short_fragment"
        list << Finding.new(
          code: "adjust_flexible_neighbours",
          severity: "suggestion",
          message: "Adjust surrounding flexible periods to absorb the #{minutes}-minute fragment.",
          details: gap
        )
      end
      list
    end
  end
end
