# frozen_string_literal: true

# ED2-07B+ School Day Designer foundation (Core).
# Additive only — does not seed owner DB with operational structures or templates adopted by schools.
class Ed207bPlusSchoolDayStructures < ActiveRecord::Migration[8.1]
  def change
    create_table :school_day_structures, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.uuid :organisation_id, null: false
      t.uuid :school_id, null: false
      t.string :name, null: false
      t.string :kind, null: false, default: "custom"
      t.string :status, null: false, default: "active"
      t.uuid :current_draft_revision_id
      t.uuid :approved_revision_id
      t.jsonb :metadata, null: false, default: {}
      t.timestamps
    end
    add_index :school_day_structures, [ :school_id, :name ], unique: true, name: "index_school_day_structures_identity"
    add_check_constraint :school_day_structures,
      "status IN ('active','archived')",
      name: "school_day_structures_status"
    add_check_constraint :school_day_structures,
      "kind IN ('regular','friday','saturday','early_childhood','primary','junior_high','senior_high','morning_shift','afternoon_shift','examination','special','custom')",
      name: "school_day_structures_kind"

    create_table :school_day_revisions, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.uuid :structure_id, null: false
      t.uuid :organisation_id, null: false
      t.uuid :school_id, null: false
      t.integer :revision_number, null: false
      t.string :status, null: false, default: "draft"
      t.string :source, null: false, default: "manual"
      t.string :opens_at_local, null: false, default: "07:30"
      t.string :closes_at_local, null: false, default: "15:00"
      t.string :timezone, null: false, default: "Africa/Accra"
      t.integer :lock_version, null: false, default: 0
      t.jsonb :planning_inputs, null: false, default: {}
      t.jsonb :capacity_summary, null: false, default: {}
      t.jsonb :metadata, null: false, default: {}
      t.datetime :validated_at
      t.datetime :approved_at
      t.uuid :approved_by_id
      t.timestamps
    end
    add_index :school_day_revisions, [ :structure_id, :revision_number ], unique: true, name: "index_school_day_revisions_number"
    add_foreign_key :school_day_revisions, :school_day_structures, column: :structure_id
    add_check_constraint :school_day_revisions,
      "status IN ('draft','validated','approved','archived')",
      name: "school_day_revisions_status"
    add_check_constraint :school_day_revisions,
      "source IN ('manual','guided','template','planning_engine','copy')",
      name: "school_day_revisions_source"

    create_table :school_day_activities, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.uuid :revision_id, null: false
      t.integer :position, null: false, default: 0
      t.string :code, null: false
      t.string :label, null: false
      t.string :activity_type, null: false, default: "custom"
      t.string :allocation_policy, null: false, default: "designated_restricted"
      t.string :starts_at_local, null: false
      t.string :ends_at_local, null: false
      t.integer :duration_minutes, null: false
      t.boolean :fixed_start, null: false, default: false
      t.boolean :fixed_end, null: false, default: false
      t.integer :transition_after_minutes, null: false, default: 0
      t.jsonb :metadata, null: false, default: {}
      t.timestamps
    end
    add_index :school_day_activities, [ :revision_id, :position ]
    add_index :school_day_activities, [ :revision_id, :code ], unique: true
    add_foreign_key :school_day_activities, :school_day_revisions, column: :revision_id
    add_check_constraint :school_day_activities,
      "allocation_policy IN ('ordinary_teaching','protected_non_teaching','designated_restricted','fixed_scheduled','unallocated')",
      name: "school_day_activities_allocation_policy"
    add_check_constraint :school_day_activities,
      "duration_minutes > 0",
      name: "school_day_activities_duration_positive"
    add_check_constraint :school_day_activities,
      "transition_after_minutes >= 0",
      name: "school_day_activities_transition_nonneg"

    create_table :school_day_assignments, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.uuid :organisation_id, null: false
      t.uuid :school_id, null: false
      t.uuid :structure_id, null: false
      t.string :scope_type, null: false, default: "school"
      t.uuid :scope_id
      t.integer :day_of_week
      t.uuid :campus_id
      t.uuid :education_level_id
      t.uuid :class_section_id
      t.string :shift_key
      t.uuid :academic_year_id
      t.uuid :academic_period_id
      t.date :effective_from
      t.date :effective_to
      t.integer :priority, null: false, default: 0
      t.string :status, null: false, default: "active"
      t.jsonb :metadata, null: false, default: {}
      t.timestamps
    end
    add_index :school_day_assignments, [ :school_id, :scope_type, :scope_id, :day_of_week ], name: "index_school_day_assignments_scope"
    add_foreign_key :school_day_assignments, :school_day_structures, column: :structure_id
    add_check_constraint :school_day_assignments,
      "scope_type IN ('school','campus','education_level','class_section','shift')",
      name: "school_day_assignments_scope_type"
    add_check_constraint :school_day_assignments,
      "status IN ('active','archived')",
      name: "school_day_assignments_status"
    add_check_constraint :school_day_assignments,
      "day_of_week IS NULL OR (day_of_week >= 0 AND day_of_week <= 6)",
      name: "school_day_assignments_weekday"

    create_table :school_day_date_exceptions, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.uuid :organisation_id, null: false
      t.uuid :school_id, null: false
      t.uuid :campus_id
      t.uuid :class_section_id
      t.date :on_date, null: false
      t.uuid :structure_id
      t.boolean :non_teaching, null: false, default: false
      t.string :reason, null: false, default: "special"
      t.string :status, null: false, default: "active"
      t.jsonb :metadata, null: false, default: {}
      t.timestamps
    end
    add_index :school_day_date_exceptions, [ :school_id, :on_date, :campus_id, :class_section_id ],
              unique: true, name: "index_school_day_date_exceptions_unique"
    add_foreign_key :school_day_date_exceptions, :school_day_structures, column: :structure_id
    add_check_constraint :school_day_date_exceptions,
      "status IN ('active','archived')",
      name: "school_day_date_exceptions_status"

    create_table :school_day_templates, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.string :source, null: false, default: "institution"
      t.uuid :organisation_id
      t.uuid :school_id
      t.string :key, null: false
      t.string :name, null: false
      t.string :kind, null: false, default: "custom"
      t.integer :template_version, null: false, default: 1
      t.string :status, null: false, default: "active"
      t.boolean :illustrative, null: false, default: true
      t.jsonb :payload, null: false, default: {}
      t.jsonb :metadata, null: false, default: {}
      t.timestamps
    end
    add_index :school_day_templates, [ :source, :organisation_id, :school_id, :key, :template_version ],
              unique: true, name: "index_school_day_templates_identity"
    add_check_constraint :school_day_templates,
      "source IN ('system','institution')",
      name: "school_day_templates_source"
    add_check_constraint :school_day_templates,
      "status IN ('active','archived')",
      name: "school_day_templates_status"

    create_table :school_day_guided_sessions, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.uuid :organisation_id, null: false
      t.uuid :school_id, null: false
      t.uuid :actor_id, null: false
      t.uuid :structure_id
      t.uuid :draft_revision_id
      t.string :status, null: false, default: "in_progress"
      t.string :current_step, null: false, default: "scope"
      t.jsonb :answers, null: false, default: {}
      t.jsonb :candidates, null: false, default: []
      t.jsonb :metadata, null: false, default: {}
      t.timestamps
    end
    add_index :school_day_guided_sessions, [ :school_id, :actor_id, :status ]
    add_foreign_key :school_day_guided_sessions, :school_day_structures, column: :structure_id
    add_foreign_key :school_day_guided_sessions, :school_day_revisions, column: :draft_revision_id
    add_check_constraint :school_day_guided_sessions,
      "status IN ('in_progress','completed','abandoned')",
      name: "school_day_guided_sessions_status"

    create_table :school_day_insight_dismissals, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.uuid :organisation_id, null: false
      t.uuid :school_id, null: false
      t.uuid :revision_id, null: false
      t.string :insight_code, null: false
      t.uuid :actor_id
      t.datetime :dismissed_at, null: false
      t.jsonb :metadata, null: false, default: {}
      t.timestamps
    end
    add_index :school_day_insight_dismissals, [ :revision_id, :insight_code ], unique: true,
              name: "index_school_day_insight_dismissals_unique"
    add_foreign_key :school_day_insight_dismissals, :school_day_revisions, column: :revision_id

    add_column :timetable_calendars, :school_day_structure_id, :uuid
    add_foreign_key :timetable_calendars, :school_day_structures, column: :school_day_structure_id
  end
end
