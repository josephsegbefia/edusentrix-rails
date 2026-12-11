# frozen_string_literal: true

require "csv"

module Academics
  class SubjectCsvExporter
    HEADERS = [
      "name",
      "code",
      "status",
      "category",
      "levels",
      "stages",
      "class_offerings",
      "teachers",
      "offerings"
    ].freeze

    def initialize(directory:)
      @directory = directory
    end

    def call
      Exports::SafeCsv.generate do |csv|
        csv << HEADERS
        @directory.export_relation.find_each do |subject|
          row = @directory.row_for(subject)
          csv << Exports::SafeCsv.row([
            subject.name,
            subject.code,
            subject.status,
            row.category,
            row.level_names.join("; "),
            row.bands.map { |band| Localization::EducationPacks.band_label(band) }.join("; "),
            row.class_count,
            row.teacher_count,
            row.offering_count
          ])
        end
      end
    end
  end
end