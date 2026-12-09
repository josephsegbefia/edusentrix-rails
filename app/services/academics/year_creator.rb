# frozen_string_literal: true

module Academics
  # Transactional academic-year creation with optional reviewed period drafts.
  class YearCreator
    class Error < StandardError; end

    def initialize(organisation:, school:, actor: nil)
      @organisation = organisation
      @school = school
      @actor = actor
    end

    def create!(name:, starts_on:, ends_on:, status: "draft", notes: nil, periods: [], mark_active: false)
      starts_on = Date.parse(starts_on.to_s)
      ends_on = Date.parse(ends_on.to_s)
      raise Error, "End date must be on or after start date" if ends_on < starts_on

      period_rows = Array(periods).map { |row| row.deep_stringify_keys }
      errors = PeriodPlanner.validate_rows(period_rows, year_starts: starts_on, year_ends: ends_on)
      raise Error, errors.to_sentence if errors.any?

      create_status = (mark_active || status.to_s == "active") ? "draft" : status.to_s
      create_status = "draft" unless AcademicYear::STATUSES.include?(create_status)

      year = nil
      ActiveRecord::Base.transaction do
        year = AcademicYear.create!(
          organisation: @organisation,
          school: @school,
          name: name.to_s.strip,
          starts_on: starts_on,
          ends_on: ends_on,
          status: create_status,
          notes: notes
        )

        period_rows.each_with_index do |row, index|
          year.academic_periods.create!(
            organisation: @organisation,
            school: @school,
            name: row["name"].presence || "Period #{index + 1}",
            period_kind: row["period_kind"].presence || Localization::EducationPacks.suggested_period_kind(@school.country_code),
            position: row["position"].presence || (index + 1),
            starts_on: Date.parse(row["starts_on"].to_s),
            ends_on: Date.parse(row["ends_on"].to_s),
            status: row["status"].presence || "planned"
          )
        end

        if mark_active || status.to_s == "active"
          AcademicYearLifecycle.new(organisation: @organisation, school: @school, actor: @actor)
                               .activate!(year, archive_others: true)
        end
      end
      year.reload

    rescue ActiveRecord::RecordInvalid => error
      raise Error, error.record.errors.full_messages.to_sentence
    end

    def duplicate_structure!(source_year, name:, starts_on:, ends_on:, status: "draft")
      raise Error, "Source year not found" unless source_year&.school_id == @school.id

      starts_on = Date.parse(starts_on.to_s)
      ends_on = Date.parse(ends_on.to_s)
      source_span = (source_year.ends_on - source_year.starts_on).to_i
      target_span = (ends_on - starts_on).to_i

      periods = source_year.academic_periods.order(:position).map do |period|
        offset_start = (period.starts_on - source_year.starts_on).to_i
        offset_end = (period.ends_on - source_year.starts_on).to_i
        # Preserve relative placement when year lengths differ slightly.
        scale = source_span.positive? ? (target_span.to_f / source_span) : 1.0
        mapped_start = starts_on + (offset_start * scale).round
        mapped_end = starts_on + (offset_end * scale).round
        mapped_end = [ mapped_end, ends_on ].min
        mapped_start = [ mapped_start, ends_on ].min
        {
          "name" => period.name,
          "period_kind" => period.period_kind,
          "position" => period.position,
          "starts_on" => mapped_start.iso8601,
          "ends_on" => [ mapped_end, mapped_start ].max.iso8601,
          "status" => "planned"
        }
      end

      create!(name: name, starts_on: starts_on, ends_on: ends_on, status: status, periods: periods)
    end
  end
end
