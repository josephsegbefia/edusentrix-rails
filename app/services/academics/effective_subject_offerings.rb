# frozen_string_literal: true

module Academics
  # Resolves the effective subject set for a class without double-counting
  # level-wide and class-specific offering rows for the same subject.
  #
  # Class-specific offerings override/replace the level-wide row for that subject.
  # Archived offerings are excluded. Does not mutate owner data.
  class EffectiveSubjectOfferings
    Entry = Data.define(
      :subject_id, :subject, :source, :offering_id, :education_level_id, :class_section_id
    )

    def initialize(school:, academic_year:, class_section:)
      @school = school
      @academic_year = academic_year
      @class_section = class_section
    end

    def entries
      @entries ||= begin
        scope = SubjectOffering.active.where(
          school_id: @school.id,
          academic_year_id: @academic_year.id
        ).includes(:subject)

        class_rows = scope.where(class_section_id: @class_section.id).to_a
        level_rows = if @class_section.education_level_id.present?
          scope.where(class_section_id: nil, education_level_id: @class_section.education_level_id).to_a
        else
          []
        end

        by_subject = {}
        level_rows.each do |row|
          by_subject[row.subject_id] = Entry.new(
            row.subject_id, row.subject, "level_wide", row.id, row.education_level_id, nil
          )
        end
        class_rows.each do |row|
          by_subject[row.subject_id] = Entry.new(
            row.subject_id, row.subject, "class_specific", row.id, row.education_level_id, row.class_section_id
          )
        end
        by_subject.values.sort_by { |entry| entry.subject&.name.to_s.downcase }
      end
    end

    def subject_ids
      entries.map(&:subject_id)
    end

    def include_subject?(subject_id)
      subject_ids.include?(subject_id)
    end
  end
end
