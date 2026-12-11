# frozen_string_literal: true

require "csv"

module People
  class StudentCsvExporter
    HEADERS = [
      "student_identifier",
      "given_name",
      "family_name",
      "other_names",
      "status",
      "gender",
      "date_of_birth",
      "campus",
      "class",
      "education_level",
      "enrolled_on"
    ].freeze

    def initialize(directory:)
      @directory = directory
    end

    def call
      Exports::SafeCsv.generate do |csv|
        csv << HEADERS
        @directory.export_relation.find_each do |student|
          placement = student.current_class_placement
          section = placement&.class_section
          enrolment = student.current_enrolment

          csv << Exports::SafeCsv.row([
            student.student_identifier,
            student.given_name,
            student.family_name,
            student.other_names,
            student.status,
            student.gender,
            student.date_of_birth&.iso8601,
            student.primary_campus&.display_name,
            section&.name,
            section&.education_level&.name,
            enrolment&.enrolled_on&.iso8601
          ])
        end
      end
    end
  end
end