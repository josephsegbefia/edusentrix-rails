# frozen_string_literal: true

# ED2-07S-02 Unified scheduling foundation.
# Additive Core scheduling tables + Timetable allocation clock times.
# Do NOT apply to owner-managed DB without explicit authorization.
class Ed207s02UnifiedSchedulingFoundation < ActiveRecord::Migration[8.1]
  def up
    create_scheduling_routines!
    create_scheduling_routine_intervals!
    create_scheduling_routine_assignments!
    create_scheduling_setup_sessions!
    evolve_time_slots!
    evolve_allocations!
  end

  def down
    revert_allocations!
    revert_time_slots!
    drop_table :scheduling_setup_sessions, if_exists: true
    drop_table :scheduling_routine_assignments, if_exists: true
    drop_table :scheduling_routine_intervals, if_exists: true
    drop_table :scheduling_routines, if_exists: true
  end

  private

  def create_scheduling_routines!
    create_table :scheduling_routines, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.uuid :organisation_id, null: false
      t.uuid :school_id, null: false
      t.string :name, null: false
      t.string :status, null: false, default: "draft"
      t.string :approach, null: false, default: "structured"
      t.string :timezone, null: false
      t.string :opens_at_local
      t.string :closes_at_local
      t.string :teaching_starts_at_local
      t.string :teaching_ends_at_local
      t.string :arrival_starts_at_local
      t.string :arrival_ends_at_local
      t.string :dismissal_starts_at_local
      t.string :dismissal_ends_at_local
      t.integer :ordinary_lesson_minutes
      t.integer :transition_minutes, null: false, default: 0
      t.integer :lock_version, null: false, default: 0
      t.uuid :confirmed_by_id
      t.datetime :confirmed_at
      t.uuid :superseded_by_id
      t.jsonb :metadata, null: false, default: {}
      t.timestamps
    end
    add_index :scheduling_routines, [ :school_id, :status ]
    add_index :scheduling_routines, [ :school_id, :name ]
    add_check_constraint :scheduling_routines,
      "status IN ('draft','ready','active','superseded','archived')",
      name: "scheduling_routines_status"
    add_check_constraint :scheduling_routines,
      "approach IN ('structured','flexible','mixed_segment')",
      name: "scheduling_routines_approach"
  end

  def create_scheduling_routine_intervals!
    create_table :scheduling_routine_intervals, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.uuid :routine_id, null: false
      t.string :classification, null: false
      t.string :label, null: false
      t.string :starts_at_local
      t.string :ends_at_local
      t.integer :duration_minutes
      t.string :placement_rule, null: false, default: "fixed"
      t.jsonb :placement_payload, null: false, default: {}
      t.integer :period_unit
      t.jsonb :merged_block, null: false, default: {}
      t.integer :position, null: false, default: 0
      t.string :provenance, null: false, default: "confirmed"
      t.jsonb :metadata, null: false, default: {}
      t.timestamps
    end
    add_index :scheduling_routine_intervals, [ :routine_id, :position ]
    add_foreign_key :scheduling_routine_intervals, :scheduling_routines, column: :routine_id
    add_check_constraint :scheduling_routine_intervals,
      "classification IN ('ordinary_teaching','flexible_teaching','protected_non_teaching','break','meal','assembly','registration','transition','arrival','dismissal','independent_study','custom','unallocated','unknown')",
      name: "scheduling_routine_intervals_classification"
    add_check_constraint :scheduling_routine_intervals,
      "placement_rule IN ('fixed','relative_after_period','flexible_window','unknown')",
      name: "scheduling_routine_intervals_placement"
    add_check_constraint :scheduling_routine_intervals,
      "provenance IN ('confirmed','derived','suggested','reused','unknown')",
      name: "scheduling_routine_intervals_provenance"
  end

  def create_scheduling_routine_assignments!
    create_table :scheduling_routine_assignments, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.uuid :routine_id, null: false
      t.uuid :organisation_id, null: false
      t.uuid :school_id, null: false
      t.uuid :campus_id
      t.uuid :education_level_id
      t.uuid :class_section_id
      t.string :shift_key
      t.jsonb :weekdays, null: false, default: []
      t.date :effective_from
      t.date :effective_to
      t.integer :priority, null: false, default: 100
      t.string :status, null: false, default: "active"
      t.jsonb :metadata, null: false, default: {}
      t.timestamps
    end
    add_index :scheduling_routine_assignments, [ :school_id, :status ]
    add_index :scheduling_routine_assignments, :routine_id
    add_foreign_key :scheduling_routine_assignments, :scheduling_routines, column: :routine_id
    add_check_constraint :scheduling_routine_assignments,
      "status IN ('active','archived')",
      name: "scheduling_routine_assignments_status"
  end

  def create_scheduling_setup_sessions!
    create_table :scheduling_setup_sessions, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.uuid :organisation_id, null: false
      t.uuid :school_id, null: false
      t.uuid :actor_id, null: false
      t.string :status, null: false, default: "in_progress"
      t.string :current_question, null: false, default: "q.approach"
      t.jsonb :answers, null: false, default: {}
      t.jsonb :metadata, null: false, default: {}
      t.uuid :active_routine_id
      t.timestamps
    end
    add_index :scheduling_setup_sessions, [ :school_id, :actor_id, :status ]
    add_check_constraint :scheduling_setup_sessions,
      "status IN ('in_progress','completed','abandoned')",
      name: "scheduling_setup_sessions_status"
  end

  def evolve_time_slots!
    add_column :timetable_time_slots, :weekdays, :jsonb, null: false, default: []
    add_column :timetable_time_slots, :scheduling_routine_id, :uuid
    add_column :timetable_time_slots, :source, :string, null: false, default: "manual"
    add_index :timetable_time_slots, :scheduling_routine_id
    add_check_constraint :timetable_time_slots,
      "source IN ('manual','derived_from_routine')",
      name: "timetable_time_slots_source"
  end

  def evolve_allocations!
    add_column :timetable_allocations, :starts_at_local, :string
    add_column :timetable_allocations, :ends_at_local, :string
    add_column :timetable_allocations, :duration_minutes, :integer

    # Backfill from linked time slots where present.
    execute <<~SQL.squish
      UPDATE timetable_allocations AS a
      SET starts_at_local = s.starts_at_local,
          ends_at_local = s.ends_at_local,
          duration_minutes = s.duration_minutes
      FROM timetable_time_slots AS s
      WHERE a.time_slot_id = s.id
        AND a.starts_at_local IS NULL
    SQL

    change_column_null :timetable_allocations, :starts_at_local, false
    change_column_null :timetable_allocations, :ends_at_local, false
    change_column_null :timetable_allocations, :duration_minutes, false

    remove_index :timetable_allocations, name: "index_timetable_allocations_class_slot"
    change_column_null :timetable_allocations, :time_slot_id, true
    add_index :timetable_allocations,
      [ :version_id, :day_of_week, :time_slot_id, :class_section_id ],
      unique: true,
      name: "index_timetable_allocations_class_slot",
      where: "time_slot_id IS NOT NULL"
    add_index :timetable_allocations,
      [ :version_id, :day_of_week, :class_section_id, :starts_at_local ],
      name: "index_timetable_allocations_class_day_start"
  end

  def revert_allocations!
    remove_index :timetable_allocations, name: "index_timetable_allocations_class_day_start", if_exists: true
    remove_index :timetable_allocations, name: "index_timetable_allocations_class_slot", if_exists: true
    # Refuse down if flexible allocations exist without slots.
    execute <<~SQL.squish
      UPDATE timetable_allocations SET time_slot_id = time_slot_id WHERE time_slot_id IS NOT NULL
    SQL
    change_column_null :timetable_allocations, :time_slot_id, false
    add_index :timetable_allocations,
      [ :version_id, :day_of_week, :time_slot_id, :class_section_id ],
      unique: true,
      name: "index_timetable_allocations_class_slot"
    remove_column :timetable_allocations, :duration_minutes
    remove_column :timetable_allocations, :ends_at_local
    remove_column :timetable_allocations, :starts_at_local
  end

  def revert_time_slots!
    remove_check_constraint :timetable_time_slots, name: "timetable_time_slots_source", if_exists: true
    remove_index :timetable_time_slots, :scheduling_routine_id, if_exists: true
    remove_column :timetable_time_slots, :source, if_exists: true
    remove_column :timetable_time_slots, :scheduling_routine_id, if_exists: true
    remove_column :timetable_time_slots, :weekdays, if_exists: true
  end
end
