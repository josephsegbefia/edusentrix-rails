# frozen_string_literal: true

module Academics
  # Deterministic academic-period suggestions. Clearly labelled as suggestions —
  # never silent persistence. Country packs inform kind/count; not universal Ghana terms.
  class PeriodPlanner
    Draft = Data.define(:name, :period_kind, :position, :starts_on, :ends_on, :break_days_before)

    def self.suggest_year_name(from_name: nil, today: Date.current)
      if from_name.to_s =~ /(\d{4})\s*[\/\-]\s*(\d{4})/
        return "#{Regexp.last_match(1).to_i + 1}/#{Regexp.last_match(2).to_i + 1}"
      end
      if from_name.to_s =~ /\b(\d{4})\b/
        y = Regexp.last_match(1).to_i + 1
        return y.to_s
      end

      # Suggestion only — schools may start any month; August+ is a common northern-hemisphere cue.
      start_year = today.month >= 8 ? today.year : today.year - 1
      "#{start_year}/#{start_year + 1}"
    end

    def self.advance_dates(starts_on:, ends_on:)
      return [ nil, nil ] if starts_on.blank? || ends_on.blank?

      span = (ends_on - starts_on).to_i
      next_start = ends_on + 1
      [ next_start, next_start + span ]
    end

    def initialize(country_code:, starts_on:, ends_on:, period_kind: nil, period_count: nil)
      @country_code = country_code.to_s.upcase
      @starts_on = starts_on
      @ends_on = ends_on
      @period_kind = period_kind.presence || Localization::EducationPacks.suggested_period_kind(@country_code)
      @period_count = (period_count.presence || Localization::EducationPacks.suggested_period_count(@country_code)).to_i
    end

    def drafts
      return [] if @starts_on.blank? || @ends_on.blank? || @ends_on < @starts_on
      return [] if @period_count < 1

      span = (@ends_on - @starts_on).to_i + 1
      chunk = [ (span / @period_count.to_f).floor, 1 ].max
      drafts = []
      cursor = @starts_on
      @period_count.times do |index|
        starts = cursor
        ends = index == @period_count - 1 ? @ends_on : [ starts + chunk - 1, @ends_on ].min
        break_days = index.zero? ? 0 : (starts - drafts.last.ends_on - 1).to_i
        drafts << Draft.new(
          name: "#{@period_kind.to_s.humanize} #{index + 1}",
          period_kind: @period_kind,
          position: index + 1,
          starts_on: starts,
          ends_on: ends,
          break_days_before: [ break_days, 0 ].max
        )
        cursor = ends + 1
        break if cursor > @ends_on
      end
      drafts
    end

    def self.normalize_sequential!(rows)
      rows = rows.map(&:deep_stringify_keys)
      rows.each_with_index do |row, index|
        starts = Date.parse(row["starts_on"].to_s)
        ends = Date.parse(row["ends_on"].to_s)
        if index.positive?
          prev_end = Date.parse(rows[index - 1]["ends_on"].to_s)
          starts = prev_end + 1 if starts <= prev_end
        end
        ends = starts + 1 if ends <= starts
        row["starts_on"] = starts.iso8601
        row["ends_on"] = ends.iso8601
        row["break_days_before"] = index.zero? ? 0 : (starts - Date.parse(rows[index - 1]["ends_on"].to_s) - 1)
      end
      rows
    rescue ArgumentError
      rows
    end

    def self.period_row_from(record)
      {
        "name" => record.name,
        "starts_on" => record.starts_on.iso8601,
        "ends_on" => record.ends_on.iso8601
      }
    end

    # Validates a full period set for a year. Holiday gaps between periods are allowed.
    def self.validate_rows(rows, year_starts:, year_ends:)
      errors = []
      parsed = []
      Array(rows).each_with_index do |row, index|
        row = row.deep_stringify_keys
        starts = Date.parse(row["starts_on"].to_s)
        ends = Date.parse(row["ends_on"].to_s)
        if ends < starts
          errors << "Period #{index + 1}: end date must be on or after start date"
        end
        if starts < year_starts || ends > year_ends
          errors << "Period #{index + 1}: dates must fall within the academic year"
        end
        parsed << [ starts, ends, row["name"].presence || "Period #{index + 1}" ]
      end
      parsed.sort_by(&:first).each_cons(2) do |(a_start, a_end, a_name), (b_start, _b_end, b_name)|
        if b_start <= a_end
          errors << "#{b_name} overlaps #{a_name}"
        end
      end
      errors
    rescue ArgumentError
      [ "One or more period dates are invalid" ]
    end
  end
end
