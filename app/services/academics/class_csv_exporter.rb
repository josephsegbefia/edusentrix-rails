# frozen_string_literal: true

require "csv"

module Academics
  class ClassCsvExporter
    HEADERS = [
      "name",
      "section_label",
      "status",
      "education_level",
      "education_level_key",
      "stage",
      "campus",
      "academic_year",
      "class_teacher",
      "capacity",
      "students"
    ].freeze

    def initialize(directory:)
      @directory = directory
    end

    def call
      Exports::SafeCsv.generate do |csv|
        csv << HEADERS
        @directory.export_relation.find_each do |section|
          level = section.education_level
          csv << Exports::SafeCsv.row([
            section.name,
            section.section_label,
            section.status,
            level&.name,
            level&.key,
            Localization::EducationPacks.band_label(level&.band || "other"),
            section.campus&.display_name,
            section.academic_year&.name,
            section.class_teacher&.display_name,
            section.capacity,
            @directory.student_count_for(section.id)
          ])
        end
      end
    end
  end
end