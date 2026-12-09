# frozen_string_literal: true

require "csv"

module People
  # Imports staff identity rows only. Login invites stay on the staff show page.
  # subjects/homerooms columns from exports are ignored (assignment is a separate workflow).
  # preview does not mutate operational records.
  class StaffCsvImporter
    class Error < StandardError; end

    Result = Data.define(:created, :skipped, :errors)
    Preview = Data.define(:valid_rows, :invalid_rows, :duplicates, :ignored_columns, :errors, :sample)

    IDENTITY_HEADERS = %i[
      display_name given_name family_name employee_code staff_category
      employment_status campus contact_email contact_phone_e164 notes
    ].freeze
    IGNORED_EXPORT_HEADERS = %i[subjects homerooms].freeze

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

      Preview.new(valid, invalid, duplicates, IGNORED_EXPORT_HEADERS.map(&:to_s), errors.first(20), sample)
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

        StaffMember.create!(outcome[:attrs])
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
      name = row[:display_name].to_s.strip.presence ||
             [ row[:given_name], row[:family_name] ].map { |part| part.to_s.strip }.reject(&:blank?).join(" ").presence
      if name.blank?
        return { status: :invalid, error: "Line #{line}: display_name is required" }
      end

      code = row[:employee_code].to_s.strip.presence
      if code.present? && StaffMember.exists?(school_id: @school.id, employee_code: code)
        return { status: :duplicate, error: "Line #{line}: employee_code #{code} already exists" }
      end

      category = row[:staff_category].to_s.strip.presence || "teacher"
      category = "teacher" unless StaffMember::CATEGORIES.include?(category)
      status = row[:employment_status].to_s.strip.presence || "active"
      status = "active" unless StaffMember::STATUSES.include?(status)
      campus = resolve_campus(row[:campus].to_s.strip.presence)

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
          contact_email: row[:contact_email].to_s.strip.presence,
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
