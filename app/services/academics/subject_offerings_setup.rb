# frozen_string_literal: true

module Academics
  # V1-style offerings wizard: ensure catalogue subjects, then offer to grades
  # and optionally to every class group inside those grades.
  class SubjectOfferingsSetup
    class Error < StandardError; end

    Result = Data.define(:subjects_created, :offerings_created, :offerings_skipped, :classes_linked)

    def initialize(organisation:, school:)
      @organisation = organisation
      @school = school
      @catalogue = SubjectCatalogueSetup.new(organisation: organisation, school: school)
    end

    def pack_label
      Localization::EducationPacks.pack_label(@school.country_code)
    end

    def templates
      @catalogue.templates
    end

    def call!(
      academic_year:,
      education_level_ids:,
      subject_names: [],
      custom_subjects: [],
      assign_to_classes: false
    )
      year = @school.academic_years.find(academic_year.id)
      levels = @school.education_levels.active.where(id: Array(education_level_ids)).ordered
      raise Error, "Select at least one grade" if levels.empty?

      names = normalize_names(subject_names, custom_subjects)
      raise Error, "Select at least one subject" if names.empty?

      subjects_created = []
      offerings_created = []
      offerings_skipped = 0
      classes_linked = 0

      ActiveRecord::Base.transaction do
        subjects = names.map { |entry| ensure_subject!(entry, subjects_created) }

        class_sections = if ActiveModel::Type::Boolean.new.cast(assign_to_classes)
                           @school.class_sections.active.where(
                             academic_year_id: year.id,
                             education_level_id: levels.map(&:id)
                           )
                         else
                           ClassSection.none
                         end


        subjects.each do |subject|
          levels.each do |level|
            if SubjectOffering.exists?(
              subject_id: subject.id,
              academic_year_id: year.id,
              education_level_id: level.id,
              class_section_id: nil
            )
              offerings_skipped += 1
            else
              offerings_created << SubjectOffering.create!(
                organisation: @organisation,
                school: @school,
                subject: subject,
                academic_year: year,
                education_level: level,
                status: "active"
              )
            end
          end

          class_sections.each do |klass|
            if SubjectOffering.exists?(
              subject_id: subject.id,
              academic_year_id: year.id,
              class_section_id: klass.id
            )
              offerings_skipped += 1
            else
              offerings_created << SubjectOffering.create!(
                organisation: @organisation,
                school: @school,
                subject: subject,
                academic_year: year,
                education_level: klass.education_level,
                class_section: klass,
                status: "active"
              )
              classes_linked += 1
            end
          end
        end
      end

      Result.new(subjects_created, offerings_created, offerings_skipped, classes_linked)
    end

    private

    def normalize_names(subject_names, custom_subjects)
      customs = Array(custom_subjects).filter_map do |row|
        next if row.blank?

        hash = row.respond_to?(:to_unsafe_h) ? row.to_unsafe_h : row.to_h
        hash = hash.with_indifferent_access
        name = hash[:name].to_s.strip.presence || hash[:display_name].to_s.strip.presence
        next if name.blank?

        { "name" => name, "code" => hash[:code].to_s.strip.presence }
      end

      Array(subject_names).map { |name| { "name" => name.to_s.strip, "code" => nil } }
        .reject { |row| row["name"].blank? }
        .concat(customs)
        .uniq { |row| row["name"].downcase }
    end

    def ensure_subject!(entry, created_bucket)
      existing = Subject.find_by(school_id: @school.id, name: entry["name"])
      return existing if existing

      subject = Subject.create!(
        organisation: @organisation,
        school: @school,
        name: entry["name"],
        code: entry["code"].presence || derived_code(entry["name"]),
        status: "active"
      )
      created_bucket << subject
      subject
    end

    def derived_code(name)
      name.to_s.upcase.gsub(/[^A-Z0-9]+/, "").first(8).presence
    end
  end
end
