# frozen_string_literal: true

require "csv"

module People
  # Imports basic student identity rows. Placement/enrolment stays on the registration wizard.
  # preview does not mutate operational records.
  class StudentCsvImporter
    class Error < StandardError; end

    Result = Data.define(:created, :skipped, :errors)
    Preview = Data.define(:valid_rows, :invalid_rows, :duplicates, :errors, :sample)

    REQUIRED = %w[given_name family_name].freeze

    def initialize(organisation:, school:, actor:, io:)
      @organisation = organisation
      @school = school
      @actor = actor
      @io = io
    end

    def preview
      rows = parse_rows
      valid = 0
      invalid = 0
      duplicates = 0
      errors = []
      sample = []

      rows.each_with_index do |row, index|
        line = index + 2
        outcome = validate_row(row, line)
        case outcome[:status]
        when :valid
          valid += 1
          sample << outcome[:summary] if sample.size < 5
        when :duplicate
          duplicates += 1
          invalid += 1
          errors << outcome[:error]
        else
          invalid += 1
          errors << outcome[:error]
        end
      end

      Preview.new(valid, invalid, duplicates, errors.first(20), sample)
    end

    def call
      created = 0
      skipped = 0
      errors = []

      parse_rows.each_with_index do |row, index|
        line = index + 2
        outcome = validate_row(row, line)
        if outcome[:status] != :valid
          errors << outcome[:error]
          skipped += 1
          next
        end

        attrs = outcome[:attrs]
        Student.create!(attrs)
        created += 1
      rescue ActiveRecord::RecordInvalid => error
        errors << "Line #{line}: #{error.record.errors.full_messages.to_sentence}"
        skipped += 1
      end

      Result.new(created, skipped, errors.first(20))
    end

    private

    def parse_rows
      raw = @io.respond_to?(:read) ? @io.read : @io.to_s
      @io.rewind if @io.respond_to?(:rewind)
      table = CSV.parse(raw, headers: true, header_converters: :symbol)
      raise Error, "CSV has no rows" if table.blank?

      table
    end

    def validate_row(row, line)
      given = row[:given_name].to_s.strip
      family = row[:family_name].to_s.strip
      if given.blank? || family.blank?
        return { status: :invalid, error: "Line #{line}: given_name and family_name are required" }
      end

      identifier = row[:student_identifier].to_s.strip.presence
      if identifier.present? && Student.exists?(school_id: @school.id, student_identifier: identifier)
        return { status: :duplicate, error: "Line #{line}: student_identifier #{identifier} already exists" }
      end

      status = row[:status].to_s.strip.presence || "active"
      unless Student::STATUSES.include?(status)
        return { status: :invalid, error: "Line #{line}: status '#{status}' is not supported" }
      end

      attrs = {
        organisation: @organisation,
        school: @school,
        primary_campus: resolve_campus(row[:campus].to_s.strip.presence),
        given_name: given,
        family_name: family,
        other_names: row[:other_names].to_s.strip.presence,
        student_identifier: identifier,
        gender: row[:gender].to_s.strip.presence,
        date_of_birth: parse_date(row[:date_of_birth]),
        status: status,
        notes: row[:notes].to_s.strip.presence
      }

      {
        status: :valid,
        attrs: attrs,
        summary: { line: line, given_name: given, family_name: family, student_identifier: identifier }
      }
    end

    def resolve_campus(name)
      return nil if name.blank?

      @school.campuses.find_by("LOWER(display_name) = ?", name.downcase)
    end

    def parse_date(value)
      return nil if value.blank?

      Date.iso8601(value.to_s.strip)
    rescue ArgumentError
      begin
        Date.parse(value.to_s.strip)
      rescue ArgumentError
        nil
      end
    end
  end
end
