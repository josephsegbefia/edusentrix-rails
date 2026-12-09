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
      CSV.generate(headers: true) do |csv|
        csv << HEADERS
        @directory.export_relation.find_each do |student|
          enrolment = student.enrolments.select { |row| row.status == "active" }.max_by(&:enrolled_on) ||
                      student.enrolments.max_by(&:enrolled_on)
          placement = enrolment&.class_placements&.find { |row| row.status == "current" } ||
                      enrolment&.class_placements&.max_by(&:placed_on)
          section = placement&.class_section

          csv << [
            student.student_identifier,
            student.given_name,
            student.family_name,
            student.other_names,
            student.status,
            student.gender,
            student.date_of_birth&.iso8601,
            student.primary_campus&.display_name || enrolment&.campus&.display_name,
            section&.name,
            section&.education_level&.name,
            enrolment&.enrolled_on&.iso8601
          ]
        end
      end
    end
  end
end
