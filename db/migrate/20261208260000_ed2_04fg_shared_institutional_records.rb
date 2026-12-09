# frozen_string_literal: true

class Ed204fgSharedInstitutionalRecords < ActiveRecord::Migration[8.1]
  def change
    create_table :academic_years, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :organisation, null: false, type: :uuid, foreign_key: true
      t.references :school, null: false, type: :uuid, foreign_key: true
      t.string :name, null: false
      t.date :starts_on, null: false
      t.date :ends_on, null: false
      t.string :status, null: false, default: "draft"
      t.text :notes
      t.timestamps
    end
    add_index :academic_years, [ :school_id, :name ], unique: true
    add_index :academic_years, [ :school_id, :status ]
    add_check_constraint :academic_years, "status IN ('draft', 'active', 'archived')", name: "academic_years_status_allowed"
    add_check_constraint :academic_years, "ends_on >= starts_on", name: "academic_years_date_order"

    create_table :academic_periods, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :organisation, null: false, type: :uuid, foreign_key: true
      t.references :school, null: false, type: :uuid, foreign_key: true
      t.references :academic_year, null: false, type: :uuid, foreign_key: true
      t.string :name, null: false
      t.string :period_kind, null: false, default: "custom"
      t.integer :position, null: false, default: 1
      t.date :starts_on, null: false
      t.date :ends_on, null: false
      t.string :status, null: false, default: "planned"
      t.timestamps
    end
    add_index :academic_periods, [ :academic_year_id, :name ], unique: true
    add_index :academic_periods, [ :school_id, :status ]
    add_check_constraint :academic_periods, "period_kind IN ('term', 'semester', 'custom')", name: "academic_periods_kind_allowed"
    add_check_constraint :academic_periods, "status IN ('planned', 'current', 'completed', 'archived')", name: "academic_periods_status_allowed"
    add_check_constraint :academic_periods, "ends_on >= starts_on", name: "academic_periods_date_order"

    create_table :education_levels, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :organisation, null: false, type: :uuid, foreign_key: true
      t.references :school, null: false, type: :uuid, foreign_key: true
      t.string :country_code, null: false, limit: 2
      t.string :key, null: false
      t.string :name, null: false
      t.string :band, null: false, default: "other"
      t.integer :position, null: false, default: 1
      t.string :status, null: false, default: "active"
      t.timestamps
    end
    add_index :education_levels, [ :school_id, :key ], unique: true
    add_check_constraint :education_levels,
      "band IN ('early_childhood', 'primary', 'junior_secondary', 'senior_secondary', 'other')",
      name: "education_levels_band_allowed"
    add_check_constraint :education_levels, "status IN ('active', 'archived')", name: "education_levels_status_allowed"

    create_table :staff_members, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :organisation, null: false, type: :uuid, foreign_key: true
      t.references :school, null: false, type: :uuid, foreign_key: true
      t.references :campus, type: :uuid, foreign_key: true
      t.references :user, type: :uuid, foreign_key: true
      t.string :employee_code
      t.string :display_name, null: false
      t.string :given_name
      t.string :family_name
      t.string :staff_category, null: false, default: "teacher"
      t.string :employment_status, null: false, default: "active"
      t.string :contact_email
      t.string :contact_phone_e164
      t.text :notes
      t.timestamps
    end
    add_index :staff_members, [ :school_id, :staff_category, :employment_status ], name: "index_staff_members_on_school_category_status"
    add_index :staff_members, [ :school_id, :employee_code ], unique: true, where: "employee_code IS NOT NULL", name: "index_staff_members_on_school_employee_code"
    add_check_constraint :staff_members, "staff_category IN ('teacher', 'administrator', 'support', 'other')", name: "staff_members_category_allowed"
    add_check_constraint :staff_members, "employment_status IN ('active', 'inactive', 'archived')", name: "staff_members_status_allowed"

    create_table :class_sections, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :organisation, null: false, type: :uuid, foreign_key: true
      t.references :school, null: false, type: :uuid, foreign_key: true
      t.references :campus, null: false, type: :uuid, foreign_key: true
      t.references :academic_year, null: false, type: :uuid, foreign_key: true
      t.references :education_level, null: false, type: :uuid, foreign_key: true
      t.uuid :class_teacher_staff_member_id
      t.string :name, null: false
      t.string :section_label
      t.integer :capacity
      t.string :status, null: false, default: "active"
      t.timestamps
    end
    add_index :class_sections, [ :academic_year_id, :campus_id, :name ], unique: true, name: "index_class_sections_on_year_campus_name"
    add_foreign_key :class_sections, :staff_members, column: :class_teacher_staff_member_id, on_delete: :nullify
    add_check_constraint :class_sections, "status IN ('active', 'archived')", name: "class_sections_status_allowed"
    add_check_constraint :class_sections, "capacity IS NULL OR capacity > 0", name: "class_sections_capacity_positive"

    create_table :subjects, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :organisation, null: false, type: :uuid, foreign_key: true
      t.references :school, null: false, type: :uuid, foreign_key: true
      t.string :code
      t.string :name, null: false
      t.string :status, null: false, default: "active"
      t.timestamps
    end
    add_index :subjects, [ :school_id, :name ], unique: true
    add_check_constraint :subjects, "status IN ('active', 'archived')", name: "subjects_status_allowed"

    create_table :subject_offerings, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :organisation, null: false, type: :uuid, foreign_key: true
      t.references :school, null: false, type: :uuid, foreign_key: true
      t.references :subject, null: false, type: :uuid, foreign_key: true
      t.references :academic_year, null: false, type: :uuid, foreign_key: true
      t.references :education_level, type: :uuid, foreign_key: true
      t.references :class_section, type: :uuid, foreign_key: true
      t.string :status, null: false, default: "active"
      t.timestamps
    end
    add_check_constraint :subject_offerings,
      "education_level_id IS NOT NULL OR class_section_id IS NOT NULL",
      name: "subject_offerings_scope_present"
    add_check_constraint :subject_offerings, "status IN ('active', 'archived')", name: "subject_offerings_status_allowed"

    create_table :teaching_assignments, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :organisation, null: false, type: :uuid, foreign_key: true
      t.references :school, null: false, type: :uuid, foreign_key: true
      t.references :staff_member, null: false, type: :uuid, foreign_key: true
      t.references :academic_year, null: false, type: :uuid, foreign_key: true
      t.references :class_section, type: :uuid, foreign_key: true
      t.references :subject, type: :uuid, foreign_key: true
      t.string :assignment_role, null: false, default: "subject_teacher"
      t.string :status, null: false, default: "active"
      t.timestamps
    end
    add_check_constraint :teaching_assignments,
      "class_section_id IS NOT NULL OR subject_id IS NOT NULL",
      name: "teaching_assignments_target_present"
    add_check_constraint :teaching_assignments,
      "assignment_role IN ('class_teacher', 'subject_teacher', 'both')",
      name: "teaching_assignments_role_allowed"
    add_check_constraint :teaching_assignments, "status IN ('active', 'archived')", name: "teaching_assignments_status_allowed"

    create_table :students, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :organisation, null: false, type: :uuid, foreign_key: true
      t.references :school, null: false, type: :uuid, foreign_key: true
      t.uuid :primary_campus_id
      t.references :user, type: :uuid, foreign_key: true
      t.string :student_identifier
      t.string :given_name, null: false
      t.string :family_name, null: false
      t.string :other_names
      t.date :date_of_birth
      t.string :gender
      t.string :status, null: false, default: "active"
      t.text :notes
      t.timestamps
    end
    add_foreign_key :students, :campuses, column: :primary_campus_id, on_delete: :nullify
    add_index :students, [ :school_id, :status ]
    add_index :students, [ :school_id, :family_name, :given_name ]
    add_index :students, [ :school_id, :student_identifier ], unique: true, where: "student_identifier IS NOT NULL", name: "index_students_on_school_identifier"
    add_check_constraint :students, "status IN ('active', 'inactive', 'alumni', 'archived')", name: "students_status_allowed"

    create_table :guardians, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :organisation, null: false, type: :uuid, foreign_key: true
      t.references :school, null: false, type: :uuid, foreign_key: true
      t.references :user, type: :uuid, foreign_key: true
      t.string :display_name, null: false
      t.string :given_name
      t.string :family_name
      t.string :contact_phone_e164
      t.string :contact_email
      t.string :status, null: false, default: "active"
      t.text :notes
      t.timestamps
    end
    add_index :guardians, [ :school_id, :status ]
    add_index :guardians, [ :school_id, :contact_phone_e164 ], where: "contact_phone_e164 IS NOT NULL", name: "index_guardians_on_school_phone"
    add_check_constraint :guardians, "status IN ('active', 'archived')", name: "guardians_status_allowed"

    create_table :guardian_relationships, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :organisation, null: false, type: :uuid, foreign_key: true
      t.references :school, null: false, type: :uuid, foreign_key: true
      t.references :guardian, null: false, type: :uuid, foreign_key: true
      t.references :student, null: false, type: :uuid, foreign_key: true
      t.string :relationship_type, null: false, default: "parent"
      t.boolean :legal_guardian, null: false, default: false
      t.boolean :emergency_contact, null: false, default: false
      t.boolean :financial_responsibility, null: false, default: false
      t.boolean :portal_access_authorized, null: false, default: false
      t.string :status, null: false, default: "active"
      t.timestamps
    end
    add_index :guardian_relationships, [ :guardian_id, :student_id ], unique: true
    add_check_constraint :guardian_relationships,
      "relationship_type IN ('parent', 'guardian', 'emergency_contact', 'other')",
      name: "guardian_relationships_type_allowed"
    add_check_constraint :guardian_relationships, "status IN ('active', 'archived')", name: "guardian_relationships_status_allowed"

    create_table :enrolments, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :organisation, null: false, type: :uuid, foreign_key: true
      t.references :school, null: false, type: :uuid, foreign_key: true
      t.references :campus, null: false, type: :uuid, foreign_key: true
      t.references :student, null: false, type: :uuid, foreign_key: true
      t.references :academic_year, null: false, type: :uuid, foreign_key: true
      t.string :status, null: false, default: "active"
      t.date :enrolled_on, null: false
      t.date :ended_on
      t.timestamps
    end
    add_index :enrolments, [ :student_id, :academic_year_id ], unique: true, where: "status = 'active'", name: "index_enrolments_one_active_per_year"
    add_index :enrolments, [ :school_id, :status ]
    add_check_constraint :enrolments,
      "status IN ('active', 'completed', 'transferred', 'withdrawn', 'archived')",
      name: "enrolments_status_allowed"

    create_table :class_placements, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :organisation, null: false, type: :uuid, foreign_key: true
      t.references :school, null: false, type: :uuid, foreign_key: true
      t.references :enrolment, null: false, type: :uuid, foreign_key: true
      t.references :class_section, null: false, type: :uuid, foreign_key: true
      t.string :status, null: false, default: "current"
      t.date :placed_on, null: false
      t.date :ended_on
      t.timestamps
    end
    add_index :class_placements, [ :enrolment_id, :class_section_id, :placed_on ], unique: true, name: "index_class_placements_unique_placement"
    add_index :class_placements, [ :enrolment_id, :status ]
    add_check_constraint :class_placements, "status IN ('current', 'historical', 'archived')", name: "class_placements_status_allowed"

    create_table :student_registration_drafts, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :organisation, null: false, type: :uuid, foreign_key: true
      t.references :school, null: false, type: :uuid, foreign_key: true
      t.uuid :actor_user_id, null: false
      t.string :current_step, null: false, default: "personal"
      t.jsonb :payload, null: false, default: {}
      t.string :idempotency_key, null: false
      t.string :status, null: false, default: "draft"
      t.uuid :completed_student_id
      t.timestamps
    end
    add_foreign_key :student_registration_drafts, :users, column: :actor_user_id
    add_foreign_key :student_registration_drafts, :students, column: :completed_student_id, on_delete: :nullify
    add_index :student_registration_drafts, :idempotency_key, unique: true
    add_index :student_registration_drafts, [ :school_id, :actor_user_id, :status ], name: "index_student_reg_drafts_on_school_actor_status"
    add_check_constraint :student_registration_drafts, "status IN ('draft', 'completed', 'abandoned')", name: "student_registration_drafts_status_allowed"
  end
end
