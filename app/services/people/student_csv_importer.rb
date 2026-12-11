# frozen_string_literal: true

require "csv"

module People
  # Imports basic student identity rows. Placement/enrolment stays on the registration wizard.
  # preview does not mutate operational records.
  class StudentCsvImporter
    class Error < StandardError; end

    Result = Data.define(:created, :skipped, :errors)
    Preview = Data.define(:valid_rows, :invalid_rows, :duplicates, :errors, :sample, :import_review_id)

    REQUIRED = %w[given_name family_name].freeze
    KNOWN_HEADERS = %i[
      given_name family_name other_names student_identifier gender date_of_birth status campus notes
    ].freeze

    def initialize(organisation:, school:, actor: nil, io:)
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
      duplicate_lines = within_file_duplicate_lines(rows)

      rows.each_with_index do |row, index|
        line = index + 2
        outcome = validate_row(row, line, within_file_duplicate_lines: duplicate_lines)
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

      Preview.new(valid, invalid, duplicates, errors.first(20), sample, nil)
    end

    def call(all_or_nothing: false)
      rows = parse_rows
      outcomes = rows.each_with_index.map { |row, index| validate_row(row, index + 2) }
      invalid = outcomes.reject { |outcome| outcome[:status] == :valid }

      if all_or_nothing && invalid.any?
        raise Error, "Import rejected: #{invalid.size} row(s) failed validation"
      end

      created = 0
      skipped = 0
      errors = []

      ActiveRecord::Base.transaction do
        outcomes.each_with_index do |outcome, index|
          line = index + 2
          if outcome[:status] != :valid
            errors << outcome[:error]
            skipped += 1
            next
          end

          Student.create!(outcome[:attrs])
          created += 1
        rescue ActiveRecord::RecordInvalid => error
          errors << "Line #{line}: #{error.record.errors.full_messages.to_sentence}"
          skipped += 1
          raise if all_or_nothing
        end

        raise Error, "Import rejected: no rows were created" if all_or_nothing && created.zero?
      end

      Result.new(created, skipped, errors.first(20))
    end

    private

    def parse_rows
      Imports::CsvSupport.read_table(@io)
    end

    def within_file_duplicate_lines(rows)
      Imports::CsvSupport.duplicate_keys_within_file(rows, :student_identifier).to_h do |entry|
        [ entry[:line], entry[:first_line] ]
      end
    end

    def validate_row(row, line, within_file_duplicate_lines: {})
      if within_file_duplicate_lines.key?(line)
        identifier = row[:student_identifier].to_s.strip
        first_line = within_file_duplicate_lines[line]
        return {
          status: :invalid,
          error: "Line #{line}: student_identifier #{identifier} duplicates line #{first_line}"
        }
      end

      given = row[:given_name].to_s.strip
      family = row[:family_name].to_s.strip
      if given.blank? || family.blank?
        return { status: :invalid, error: "Line #{line}: given_name and family_name are required" }
      end

      identifier = row[:student_identifier].to_s.strip.presence
      if identifier.present? && Student.exists?(school_id: @school.id, student_identifier: identifier)
        return { status: :duplicate, error: "Line #{line}: student_identifier #{identifier} already exists" }
      end

      status = row[:status].to_s.strip
      if status.blank?
        status = "active"
      elsif !Student::STATUSES.include?(status)
        return { status: :invalid, error: "Line #{line}: status '#{status}' is not supported" }
      end

      campus_name = row[:campus].to_s.strip
      campus = resolve_campus(campus_name.presence)
      if campus_name.present? && campus.blank?
        return { status: :invalid, error: "Line #{line}: campus '#{campus_name}' was not recognized" }
      end

      dob_outcome = parse_date(row[:date_of_birth], line: line)
      return dob_outcome if dob_outcome[:status] == :invalid

      attrs = {
        organisation: @organisation,
        school: @school,
        primary_campus: campus,
        given_name: given,
        family_name: family,
        other_names: row[:other_names].to_s.strip.presence,
        student_identifier: identifier,
        gender: row[:gender].to_s.strip.presence,
        date_of_birth: dob_outcome[:value],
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

    def parse_date(value, line:)
      raw = value.to_s.strip
      return { status: :ok, value: nil } if raw.blank?

      date = Date.iso8601(raw)
      { status: :ok, value: date }
    rescue ArgumentError
      { status: :invalid, error: "Line #{line}: date_of_birth '#{raw}' is not a valid ISO date (YYYY-MM-DD)" }
    end
  end
end