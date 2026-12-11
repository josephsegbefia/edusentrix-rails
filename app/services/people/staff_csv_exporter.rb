# frozen_string_literal: true

require "csv"

module People
  class StaffCsvExporter
    HEADERS = [
      "display_name",
      "given_name",
      "family_name",
      "employee_code",
      "staff_category",
      "employment_status",
      "contact_email",
      "contact_phone_e164",
      "campus",
      "subjects",
      "homerooms"
    ].freeze

    def initialize(directory:)
      @directory = directory
    end

    def call
      Exports::SafeCsv.generate do |csv|
        csv << HEADERS
        @directory.export_relation.find_each do |staff|
          row = @directory.row_for(staff)
          csv << Exports::SafeCsv.row([
            staff.display_name,
            staff.given_name,
            staff.family_name,
            staff.employee_code,
            staff.staff_category,
            staff.employment_status,
            staff.contact_email,
            staff.contact_phone_e164,
            staff.campus&.display_name,
            row.subject_names.join("; "),
            row.homeroom_names.join("; ")
          ])
        end
      end
    end
  end
end