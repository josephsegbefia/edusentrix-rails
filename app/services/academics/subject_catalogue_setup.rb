# frozen_string_literal: true

module Academics
  # Curriculum template → institutional subject catalogue. Templates never auto-persist.
  class SubjectCatalogueSetup
    class Error < StandardError; end

    def initialize(organisation:, school:)
      @organisation = organisation
      @school = school
    end

    def templates
      Localization::EducationPacks.subject_templates_for(@school.country_code)
    end

    def preview(selected_names:, custom_names: [])
      names = (Array(selected_names) + Array(custom_names)).map { |n| n.to_s.strip }.reject(&:blank?).uniq
      names.map do |name|
        existing = Subject.find_by(school_id: @school.id, name: name)
        { "name" => name, "duplicate" => existing.present?, "existing_id" => existing&.id }
      end
    end

    def create!(selected_names:, custom_names: [])
      rows = preview(selected_names: selected_names, custom_names: custom_names)
      raise Error, "Select at least one subject" if rows.empty?

      created = []
      ActiveRecord::Base.transaction do
        rows.reject { |row| row["duplicate"] }.each do |row|
          created << Subject.create!(
            organisation: @organisation,
            school: @school,
            name: row["name"],
            code: row["name"].to_s.upcase.gsub(/[^A-Z0-9]+/, "").first(8).presence,
            status: "active"
          )
        end
      end
      { created: created, skipped_duplicates: rows.count { |row| row["duplicate"] } }
    end

    def create_offerings!(subject_ids:, academic_year:, education_level_ids: [], class_section_ids: [])
      year = @school.academic_years.find(academic_year.id)
      subjects = @school.subjects.where(id: subject_ids)
      raise Error, "Select at least one subject" if subjects.empty?

      levels = @school.education_levels.where(id: education_level_ids)
      classes = @school.class_sections.where(id: class_section_ids)
      raise Error, "Choose at least one education level or class" if levels.empty? && classes.empty?

      created = []
      skipped = 0
      ActiveRecord::Base.transaction do
        subjects.find_each do |subject|
          levels.find_each do |level|
            if SubjectOffering.exists?(subject_id: subject.id, academic_year_id: year.id, education_level_id: level.id, class_section_id: nil)
              skipped += 1
            else
              created << SubjectOffering.create!(
                organisation: @organisation,
                school: @school,
                subject: subject,
                academic_year: year,
                education_level: level,
                status: "active"
              )
            end
          end
          classes.find_each do |klass|
            if SubjectOffering.exists?(subject_id: subject.id, academic_year_id: year.id, class_section_id: klass.id)
              skipped += 1
            else
              created << SubjectOffering.create!(
                organisation: @organisation,
                school: @school,
                subject: subject,
                academic_year: year,
                education_level: klass.education_level,
                class_section: klass,
                status: "active"
              )
            end
          end
        end
      end
      { created: created, skipped_duplicates: skipped }
    end
  end
end
