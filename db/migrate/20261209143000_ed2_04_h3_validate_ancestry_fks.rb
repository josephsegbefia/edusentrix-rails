# frozen_string_literal: true

class Ed204H3ValidateAncestryFks < ActiveRecord::Migration[8.1]
  CONSTRAINTS = %w[
    fk_students_school_organisation_ancestry
    fk_enrolments_school_organisation_ancestry
    fk_enrolments_student_school_ancestry
    fk_enrolments_year_school_ancestry
    fk_enrolments_campus_school_ancestry
    fk_class_sections_school_organisation_ancestry
    fk_class_sections_year_school_ancestry
    fk_class_sections_campus_school_ancestry
    fk_class_placements_enrolment_school_ancestry
    fk_class_placements_class_school_ancestry
    fk_subject_offerings_year_school_ancestry
    fk_teaching_assignments_year_school_ancestry
    fk_guardian_relationships_student_school_ancestry
    fk_guardian_relationships_guardian_school_ancestry
  ].freeze

  def up
    CONSTRAINTS.each do |name|
      execute "ALTER TABLE #{table_for(name)} VALIDATE CONSTRAINT #{name}"
    end
  end

  def down
    # Validated constraints remain; dropping happens in the prior migration.
  end

  private

  def table_for(name)
    {
      "fk_students_school_organisation_ancestry" => "students",
      "fk_enrolments_school_organisation_ancestry" => "enrolments",
      "fk_enrolments_student_school_ancestry" => "enrolments",
      "fk_enrolments_year_school_ancestry" => "enrolments",
      "fk_enrolments_campus_school_ancestry" => "enrolments",
      "fk_class_sections_school_organisation_ancestry" => "class_sections",
      "fk_class_sections_year_school_ancestry" => "class_sections",
      "fk_class_sections_campus_school_ancestry" => "class_sections",
      "fk_class_placements_enrolment_school_ancestry" => "class_placements",
      "fk_class_placements_class_school_ancestry" => "class_placements",
      "fk_subject_offerings_year_school_ancestry" => "subject_offerings",
      "fk_teaching_assignments_year_school_ancestry" => "teaching_assignments",
      "fk_guardian_relationships_student_school_ancestry" => "guardian_relationships",
      "fk_guardian_relationships_guardian_school_ancestry" => "guardian_relationships"
    }.fetch(name)
  end
end
