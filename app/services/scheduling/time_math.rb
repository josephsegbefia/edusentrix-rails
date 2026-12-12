# frozen_string_literal: true

module Scheduling
  # Authoritative local-time interval helpers (half-open [start, end)).
  # Cross-midnight schedules are rejected in v1 unless explicitly flagged.
  module TimeMath
    HHMM = /\A([01]\d|2[0-3]):([0-5]\d)\z/

    module_function

    def valid_hhmm?(value)
      value.is_a?(String) && value.match?(HHMM)
    end

    def parse_minutes(hhmm)
      raise ArgumentError, "invalid HH:MM: #{hhmm.inspect}" unless valid_hhmm?(hhmm)

      h, m = hhmm.split(":").map(&:to_i)
      (h * 60) + m
    end

    def format_minutes(total)
      raise ArgumentError, "negative minutes" if total.negative?

      format("%02d:%02d", total / 60, total % 60)
    end

    def duration_minutes(starts_at, ends_at)
      s = parse_minutes(starts_at)
      e = parse_minutes(ends_at)
      raise ArgumentError, "cross-midnight or non-positive duration: #{starts_at}-#{ends_at}" if e <= s

      e - s
    end

    def half_open(starts_at, ends_at)
      { start: parse_minutes(starts_at), end: parse_minutes(ends_at) }.tap do |r|
        raise ArgumentError, "non-positive interval" if r[:end] <= r[:start]
      end
    end

    def overlaps?(a_start, a_end, b_start, b_end)
      a = half_open(a_start, a_end)
      b = half_open(b_start, b_end)
      a[:start] < b[:end] && b[:start] < a[:end]
    end

    def adjacent?(a_start, a_end, b_start, b_end)
      a = half_open(a_start, a_end)
      b = half_open(b_start, b_end)
      a[:end] == b[:start] || b[:end] == a[:start]
    end

    def add_minutes(hhmm, minutes)
      format_minutes(parse_minutes(hhmm) + minutes)
    end

    def subtract_minutes(hhmm, minutes)
      format_minutes(parse_minutes(hhmm) - minutes)
    end

    # Subtract occupied half-open intervals from a window; returns free intervals.
    def remaining(window_start, window_end, occupied)
      cursor = parse_minutes(window_start)
      limit = parse_minutes(window_end)
      raise ArgumentError, "invalid window" if limit <= cursor

      blocks = occupied.map { |s, e| half_open(s, e) }.sort_by { |r| r[:start] }
      free = []
      blocks.each do |block|
        next if block[:end] <= cursor
        break if block[:start] >= limit

        free << [ format_minutes(cursor), format_minutes([ block[:start], limit ].min) ] if block[:start] > cursor
        cursor = [ cursor, block[:end] ].max
      end
      free << [ format_minutes(cursor), format_minutes(limit) ] if cursor < limit
      free
    end
  end
end
