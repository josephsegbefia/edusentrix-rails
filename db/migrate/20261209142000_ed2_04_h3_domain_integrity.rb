# frozen_string_literal: true

class Ed204H3DomainIntegrity < ActiveRecord::Migration[8.1]
  def up
    # --- Draft security ledger ---
    add_column :student_registration_drafts, :completed_steps, :jsonb, null: false, default: []
    add_column :student_registration_drafts, :expires_at, :datetime
    add_index :student_registration_drafts, :expires_at, name: "index_student_reg_drafts_on_expires_at"

    # --- Staff invitation → institutional record binding ---
    add_column :invitations, :target_staff_member_id, :uuid
    add_index :invitations, :target_staff_member_id
    add_foreign_key :invitations, :staff_members, column: :target_staff_member_id, on_delete: :nullify

    # Unique ancestry supports for composite FKs (non-destructive).
    add_index :students, [ :id, :organisation_id ], unique: true, name: "index_students_on_id_and_organisation_id"
    add_index :students, [ :id, :school_id ], unique: true, name: "index_students_on_id_and_school_id"
    add_index :enrolments, [ :id, :organisation_id ], unique: true, name: "index_enrolments_on_id_and_organisation_id"
    add_index :enrolments, [ :id, :school_id ], unique: true, name: "index_enrolments_on_id_and_school_id"
    add_index :academic_years, [ :id, :school_id ], unique: true, name: "index_academic_years_on_id_and_school_id"
    add_index :academic_years, [ :id, :organisation_id ], unique: true, name: "index_academic_years_on_id_and_organisation_id"
    add_index :class_sections, [ :id, :school_id ], unique: true, name: "index_class_sections_on_id_and_school_id"
    add_index :class_sections, [ :id, :organisation_id ], unique: true, name: "index_class_sections_on_id_and_organisation_id"
    add_index :education_levels, [ :id, :school_id ], unique: true, name: "index_education_levels_on_id_and_school_id"
    add_index :subjects, [ :id, :school_id ], unique: true, name: "index_subjects_on_id_and_school_id"
    add_index :staff_members, [ :id, :school_id ], unique: true, name: "index_staff_members_on_id_and_school_id"
    add_index :guardians, [ :id, :school_id ], unique: true, name: "index_guardians_on_id_and_school_id"
    add_index :campuses, [ :id, :organisation_id ], unique: true, name: "index_campuses_on_id_and_organisation_id"

    # Staged NOT VALID constraints — validate after preflight in a later migration when clean.
    execute <<~SQL.squish
      ALTER TABLE students
        ADD CONSTRAINT fk_students_school_organisation_ancestry
        FOREIGN KEY (school_id, organisation_id)
        REFERENCES schools (id, organisation_id)
        NOT VALID
    SQL

    execute <<~SQL.squish
      ALTER TABLE enrolments
        ADD CONSTRAINT fk_enrolments_school_organisation_ancestry
        FOREIGN KEY (school_id, organisation_id)
        REFERENCES schools (id, organisation_id)
        NOT VALID
    SQL

    execute <<~SQL.squish
      ALTER TABLE enrolments
        ADD CONSTRAINT fk_enrolments_student_school_ancestry
        FOREIGN KEY (student_id, school_id)
        REFERENCES students (id, school_id)
        NOT VALID
    SQL

    execute <<~SQL.squish
      ALTER TABLE enrolments
        ADD CONSTRAINT fk_enrolments_year_school_ancestry
        FOREIGN KEY (academic_year_id, school_id)
        REFERENCES academic_years (id, school_id)
        NOT VALID
    SQL

    execute <<~SQL.squish
      ALTER TABLE enrolments
        ADD CONSTRAINT fk_enrolments_campus_school_ancestry
        FOREIGN KEY (campus_id, school_id)
        REFERENCES campuses (id, school_id)
        NOT VALID
    SQL

    execute <<~SQL.squish
      ALTER TABLE class_sections
        ADD CONSTRAINT fk_class_sections_school_organisation_ancestry
        FOREIGN KEY (school_id, organisation_id)
        REFERENCES schools (id, organisation_id)
        NOT VALID
    SQL

    execute <<~SQL.squish
      ALTER TABLE class_sections
        ADD CONSTRAINT fk_class_sections_year_school_ancestry
        FOREIGN KEY (academic_year_id, school_id)
        REFERENCES academic_years (id, school_id)
        NOT VALID
    SQL

    execute <<~SQL.squish
      ALTER TABLE class_sections
        ADD CONSTRAINT fk_class_sections_campus_school_ancestry
        FOREIGN KEY (campus_id, school_id)
        REFERENCES campuses (id, school_id)
        NOT VALID
    SQL

    execute <<~SQL.squish
      ALTER TABLE class_placements
        ADD CONSTRAINT fk_class_placements_enrolment_school_ancestry
        FOREIGN KEY (enrolment_id, school_id)
        REFERENCES enrolments (id, school_id)
        NOT VALID
    SQL

    execute <<~SQL.squish
      ALTER TABLE class_placements
        ADD CONSTRAINT fk_class_placements_class_school_ancestry
        FOREIGN KEY (class_section_id, school_id)
        REFERENCES class_sections (id, school_id)
        NOT VALID
    SQL

    execute <<~SQL.squish
      ALTER TABLE subject_offerings
        ADD CONSTRAINT fk_subject_offerings_year_school_ancestry
        FOREIGN KEY (academic_year_id, school_id)
        REFERENCES academic_years (id, school_id)
        NOT VALID
    SQL

    execute <<~SQL.squish
      ALTER TABLE teaching_assignments
        ADD CONSTRAINT fk_teaching_assignments_year_school_ancestry
        FOREIGN KEY (academic_year_id, school_id)
        REFERENCES academic_years (id, school_id)
        NOT VALID
    SQL

    execute <<~SQL.squish
      ALTER TABLE guardian_relationships
        ADD CONSTRAINT fk_guardian_relationships_student_school_ancestry
        FOREIGN KEY (student_id, school_id)
        REFERENCES students (id, school_id)
        NOT VALID
    SQL

    execute <<~SQL.squish
      ALTER TABLE guardian_relationships
        ADD CONSTRAINT fk_guardian_relationships_guardian_school_ancestry
        FOREIGN KEY (guardian_id, school_id)
        REFERENCES guardians (id, school_id)
        NOT VALID
    SQL
  end

  def down
    execute "ALTER TABLE guardian_relationships DROP CONSTRAINT IF EXISTS fk_guardian_relationships_guardian_school_ancestry"
    execute "ALTER TABLE guardian_relationships DROP CONSTRAINT IF EXISTS fk_guardian_relationships_student_school_ancestry"
    execute "ALTER TABLE teaching_assignments DROP CONSTRAINT IF EXISTS fk_teaching_assignments_year_school_ancestry"
    execute "ALTER TABLE subject_offerings DROP CONSTRAINT IF EXISTS fk_subject_offerings_year_school_ancestry"
    execute "ALTER TABLE class_placements DROP CONSTRAINT IF EXISTS fk_class_placements_class_school_ancestry"
    execute "ALTER TABLE class_placements DROP CONSTRAINT IF EXISTS fk_class_placements_enrolment_school_ancestry"
    execute "ALTER TABLE class_sections DROP CONSTRAINT IF EXISTS fk_class_sections_campus_school_ancestry"
    execute "ALTER TABLE class_sections DROP CONSTRAINT IF EXISTS fk_class_sections_year_school_ancestry"
    execute "ALTER TABLE class_sections DROP CONSTRAINT IF EXISTS fk_class_sections_school_organisation_ancestry"
    execute "ALTER TABLE enrolments DROP CONSTRAINT IF EXISTS fk_enrolments_campus_school_ancestry"
    execute "ALTER TABLE enrolments DROP CONSTRAINT IF EXISTS fk_enrolments_year_school_ancestry"
    execute "ALTER TABLE enrolments DROP CONSTRAINT IF EXISTS fk_enrolments_student_school_ancestry"
    execute "ALTER TABLE enrolments DROP CONSTRAINT IF EXISTS fk_enrolments_school_organisation_ancestry"
    execute "ALTER TABLE students DROP CONSTRAINT IF EXISTS fk_students_school_organisation_ancestry"

    remove_index :campuses, name: "index_campuses_on_id_and_organisation_id" if index_exists?(:campuses, [ :id, :organisation_id ], name: "index_campuses_on_id_and_organisation_id")
    remove_index :guardians, name: "index_guardians_on_id_and_school_id" if index_exists?(:guardians, [ :id, :school_id ], name: "index_guardians_on_id_and_school_id")
    remove_index :staff_members, name: "index_staff_members_on_id_and_school_id" if index_exists?(:staff_members, [ :id, :school_id ], name: "index_staff_members_on_id_and_school_id")
    remove_index :subjects, name: "index_subjects_on_id_and_school_id" if index_exists?(:subjects, [ :id, :school_id ], name: "index_subjects_on_id_and_school_id")
    remove_index :education_levels, name: "index_education_levels_on_id_and_school_id" if index_exists?(:education_levels, [ :id, :school_id ], name: "index_education_levels_on_id_and_school_id")
    remove_index :class_sections, name: "index_class_sections_on_id_and_organisation_id" if index_exists?(:class_sections, [ :id, :organisation_id ], name: "index_class_sections_on_id_and_organisation_id")
    remove_index :class_sections, name: "index_class_sections_on_id_and_school_id" if index_exists?(:class_sections, [ :id, :school_id ], name: "index_class_sections_on_id_and_school_id")
    remove_index :academic_years, name: "index_academic_years_on_id_and_organisation_id" if index_exists?(:academic_years, [ :id, :organisation_id ], name: "index_academic_years_on_id_and_organisation_id")
    remove_index :academic_years, name: "index_academic_years_on_id_and_school_id" if index_exists?(:academic_years, [ :id, :school_id ], name: "index_academic_years_on_id_and_school_id")
    remove_index :enrolments, name: "index_enrolments_on_id_and_school_id" if index_exists?(:enrolments, [ :id, :school_id ], name: "index_enrolments_on_id_and_school_id")
    remove_index :enrolments, name: "index_enrolments_on_id_and_organisation_id" if index_exists?(:enrolments, [ :id, :organisation_id ], name: "index_enrolments_on_id_and_organisation_id")
    remove_index :students, name: "index_students_on_id_and_school_id" if index_exists?(:students, [ :id, :school_id ], name: "index_students_on_id_and_school_id")
    remove_index :students, name: "index_students_on_id_and_organisation_id" if index_exists?(:students, [ :id, :organisation_id ], name: "index_students_on_id_and_organisation_id")

    remove_foreign_key :invitations, column: :target_staff_member_id if foreign_key_exists?(:invitations, column: :target_staff_member_id)
    remove_index :invitations, :target_staff_member_id if index_exists?(:invitations, :target_staff_member_id)
    remove_column :invitations, :target_staff_member_id if column_exists?(:invitations, :target_staff_member_id)

    remove_index :student_registration_drafts, name: "index_student_reg_drafts_on_expires_at" if index_exists?(:student_registration_drafts, :expires_at, name: "index_student_reg_drafts_on_expires_at")
    remove_column :student_registration_drafts, :expires_at if column_exists?(:student_registration_drafts, :expires_at)
    remove_column :student_registration_drafts, :completed_steps if column_exists?(:student_registration_drafts, :completed_steps)
  end
end
