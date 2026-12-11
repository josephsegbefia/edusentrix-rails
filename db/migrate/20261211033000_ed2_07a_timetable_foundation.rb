# frozen_string_literal: true

# ED2-07A Timetable foundation. Additive only — does not seed owner DB with
# operational timetables or mark Timetable commercially purchasable.
class Ed207aTimetableFoundation < ActiveRecord::Migration[8.1]
  def change
    create_table :timetable_calendars, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.uuid :organisation_id, null: false
      t.uuid :school_id, null: false
      t.uuid :campus_id
      t.uuid :academic_year_id, null: false
      t.uuid :academic_period_id
      t.string :name, null: false
      t.string :status, null: false, default: "draft"
      t.jsonb :teaching_days, null: false, default: []
      t.jsonb :metadata, null: false, default: {}
      t.timestamps
    end
    add_index :timetable_calendars, [ :school_id, :academic_year_id, :name ], unique: true, name: "index_timetable_calendars_identity"
    add_check_constraint :timetable_calendars, "status IN ('draft','active','archived')", name: "timetable_calendars_status"

    create_table :timetable_time_slots, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.uuid :calendar_id, null: false
      t.string :code, null: false
      t.string :label, null: false
      t.string :slot_kind, null: false, default: "teaching"
      t.integer :position, null: false, default: 0
      t.string :starts_at_local, null: false
      t.string :ends_at_local, null: false
      t.integer :duration_minutes, null: false
      t.timestamps
    end
    add_index :timetable_time_slots, [ :calendar_id, :code ], unique: true
    add_foreign_key :timetable_time_slots, :timetable_calendars, column: :calendar_id
    add_check_constraint :timetable_time_slots, "slot_kind IN ('teaching','break','assembly','other')", name: "timetable_time_slots_kind"

    create_table :timetable_rooms, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.uuid :organisation_id, null: false
      t.uuid :school_id, null: false
      t.uuid :campus_id
      t.string :code, null: false
      t.string :name, null: false
      t.integer :capacity
      t.string :status, null: false, default: "active"
      t.jsonb :metadata, null: false, default: {}
      t.timestamps
    end
    add_index :timetable_rooms, [ :school_id, :code ], unique: true

    create_table :timetable_lesson_requirements, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.uuid :calendar_id, null: false
      t.uuid :class_section_id, null: false
      t.uuid :subject_id, null: false
      t.integer :lessons_per_week, null: false
      t.integer :lesson_duration_minutes
      t.uuid :preferred_staff_member_id
      t.jsonb :metadata, null: false, default: {}
      t.timestamps
    end
    add_index :timetable_lesson_requirements, [ :calendar_id, :class_section_id, :subject_id ], unique: true, name: "index_timetable_lesson_requirements_unique"
    add_foreign_key :timetable_lesson_requirements, :timetable_calendars, column: :calendar_id

    create_table :timetable_teacher_availabilities, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.uuid :calendar_id, null: false
      t.uuid :staff_member_id, null: false
      t.integer :day_of_week, null: false
      t.string :starts_at_local, null: false
      t.string :ends_at_local, null: false
      t.boolean :available, null: false, default: true
      t.jsonb :metadata, null: false, default: {}
      t.timestamps
    end
    add_index :timetable_teacher_availabilities, [ :calendar_id, :staff_member_id, :day_of_week, :starts_at_local ], unique: true, name: "index_timetable_teacher_availabilities_unique"
    add_foreign_key :timetable_teacher_availabilities, :timetable_calendars, column: :calendar_id

    create_table :timetable_constraint_rules, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.uuid :organisation_id, null: false
      t.uuid :school_id, null: false
      t.uuid :calendar_id
      t.string :code, null: false
      t.string :severity, null: false
      t.string :status, null: false, default: "active"
      t.jsonb :parameters, null: false, default: {}
      t.timestamps
    end
    add_index :timetable_constraint_rules, [ :school_id, :calendar_id, :code ], unique: true, name: "index_timetable_constraint_rules_unique"
    add_check_constraint :timetable_constraint_rules, "severity IN ('hard','soft')", name: "timetable_constraint_rules_severity"

    create_table :timetable_versions, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.uuid :calendar_id, null: false
      t.uuid :organisation_id, null: false
      t.uuid :school_id, null: false
      t.integer :version_number, null: false
      t.string :status, null: false, default: "draft"
      t.string :source, null: false, default: "manual"
      t.uuid :generated_from_request_id
      t.datetime :published_at
      t.uuid :published_by_id
      t.jsonb :input_snapshot, null: false, default: {}
      t.jsonb :quality_scores, null: false, default: {}
      t.timestamps
    end
    add_index :timetable_versions, [ :calendar_id, :version_number ], unique: true
    add_foreign_key :timetable_versions, :timetable_calendars, column: :calendar_id
    add_check_constraint :timetable_versions, "status IN ('draft','validated','published','archived','superseded')", name: "timetable_versions_status"

    create_table :timetable_generation_requests, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.uuid :calendar_id, null: false
      t.uuid :organisation_id, null: false
      t.uuid :school_id, null: false
      t.uuid :actor_id
      t.string :status, null: false, default: "queued"
      t.string :engine, null: false, default: "undecided"
      t.jsonb :input_snapshot, null: false, default: {}
      t.jsonb :progress, null: false, default: {}
      t.jsonb :result_summary, null: false, default: {}
      t.text :failure_reason
      t.datetime :started_at
      t.datetime :finished_at
      t.timestamps
    end
    add_index :timetable_generation_requests, :calendar_id
    add_foreign_key :timetable_generation_requests, :timetable_calendars, column: :calendar_id
    add_check_constraint :timetable_generation_requests,
                         "status IN ('queued','preparing','processing','finalizing','completed','failed','cancelled')",
                         name: "timetable_generation_requests_status"

    create_table :timetable_allocations, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.uuid :version_id, null: false
      t.uuid :time_slot_id, null: false
      t.integer :day_of_week, null: false
      t.uuid :class_section_id, null: false
      t.uuid :subject_id, null: false
      t.uuid :staff_member_id
      t.uuid :room_id
      t.string :source, null: false, default: "manual"
      t.jsonb :metadata, null: false, default: {}
      t.timestamps
    end
    add_index :timetable_allocations, [ :version_id, :day_of_week, :time_slot_id, :class_section_id ], unique: true, name: "index_timetable_allocations_class_slot"
    add_foreign_key :timetable_allocations, :timetable_versions, column: :version_id
    add_foreign_key :timetable_allocations, :timetable_time_slots, column: :time_slot_id

    create_table :timetable_conflicts, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.uuid :version_id, null: false
      t.string :code, null: false
      t.string :severity, null: false
      t.string :status, null: false, default: "open"
      t.string :message, null: false
      t.jsonb :allocation_ids, null: false, default: []
      t.jsonb :metadata, null: false, default: {}
      t.timestamps
    end
    add_index :timetable_conflicts, [ :version_id, :code, :status ]
    add_foreign_key :timetable_conflicts, :timetable_versions, column: :version_id
    add_check_constraint :timetable_conflicts, "severity IN ('hard','soft')", name: "timetable_conflicts_severity"
  end
end
