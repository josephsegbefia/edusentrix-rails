# frozen_string_literal: true

require "csv"

module People
  # Imports staff identity rows only. Login invites stay on the staff show page.
  # subjects/homerooms columns from exports are unsupported for import (reported explicitly).
  # preview does not mutate operational records.
  class StaffCsvImporter
    class Error < StandardError; end

    Result = Data.define(:created, :skipped, :errors)
    Preview = Data.define(:valid_rows, :invalid_rows, :duplicates, :ignored_columns, :errors, :sample, :import_review_id)

    IDENTITY_HEADERS = %i[
      display_name given_name family_name employee_code staff_category
      employment_status campus contact_email contact_phone_e164 notes
    ].freeze
    UNSUPPORTED_ASSIGNMENT_HEADERS = %i[subjects homerooms].freeze
    KNOWN_HEADERS = (IDENTITY_HEADERS + UNSUPPORTED_ASSIGNMENT_HEADERS).freeze

    def initialize(organisation:, school:, io:)
      @organisation = organisation
      @school = school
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

      Preview.new(
        valid,
        invalid,
        duplicates,
        UNSUPPORTED_ASSIGNMENT_HEADERS.map(&:to_s),
        errors.first(20),
        sample,
        nil
      )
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

          StaffMember.create!(outcome[:attrs])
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
      Imports::CsvSupport.duplicate_keys_within_file(rows, :employee_code).to_h do |entry|
        [ entry[:line], entry[:first_line] ]
      end
    end

    def validate_row(row, line, within_file_duplicate_lines: {})
      unsupported_assignment = UNSUPPORTED_ASSIGNMENT_HEADERS.find { |header| row[header].to_s.strip.present? }
      if unsupported_assignment
        return {
          status: :invalid,
          error: "Line #{line}: #{unsupported_assignment} assignment is not supported in CSV import"
        }
      end

      if within_file_duplicate_lines.key?(line)
        code = row[:employee_code].to_s.strip
        first_line = within_file_duplicate_lines[line]
        return {
          status: :invalid,
          error: "Line #{line}: employee_code #{code} duplicates line #{first_line}"
        }
      end

      name = row[:display_name].to_s.strip.presence ||
             [ row[:given_name], row[:family_name] ].map { |part| part.to_s.strip }.reject(&:blank?).join(" ").presence
      if name.blank?
        return { status: :invalid, error: "Line #{line}: display_name is required" }
      end

      code = row[:employee_code].to_s.strip.presence
      if code.present? && StaffMember.exists?(school_id: @school.id, employee_code: code)
        return { status: :duplicate, error: "Line #{line}: employee_code #{code} already exists" }
      end

      category = row[:staff_category].to_s.strip
      if category.blank?
        category = "teacher"
      elsif !StaffMember::CATEGORIES.include?(category)
        return { status: :invalid, error: "Line #{line}: staff_category '#{category}' is not supported" }
      end

      status = row[:employment_status].to_s.strip
      if status.blank?
        status = "active"
      elsif !StaffMember::STATUSES.include?(status)
        return { status: :invalid, error: "Line #{line}: employment_status '#{status}' is not supported" }
      end

      campus_name = row[:campus].to_s.strip
      campus = resolve_campus(campus_name.presence)
      if campus_name.present? && campus.blank?
        return { status: :invalid, error: "Line #{line}: campus '#{campus_name}' was not recognized" }
      end

      email = row[:contact_email].to_s.strip
      if email.present? && email !~ URI::MailTo::EMAIL_REGEXP
        return { status: :invalid, error: "Line #{line}: contact_email is not valid" }
      end

      {
        status: :valid,
        summary: { name: name, employee_code: code, category: category },
        attrs: {
          organisation: @organisation,
          school: @school,
          campus: campus,
          display_name: name,
          given_name: row[:given_name].to_s.strip.presence,
          family_name: row[:family_name].to_s.strip.presence,
          employee_code: code,
          staff_category: category,
          employment_status: status,
          contact_email: email.presence,
          contact_phone_e164: row[:contact_phone_e164].to_s.strip.presence,
          notes: row[:notes].to_s.strip.presence
        }
      }
    end

    def resolve_campus(name)
      return nil if name.blank?

      @school.campuses.find_by("LOWER(display_name) = ?", name.downcase)
    end
  end
end