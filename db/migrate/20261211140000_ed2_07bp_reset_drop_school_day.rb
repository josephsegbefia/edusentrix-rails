# frozen_string_literal: true

# ED2-07B+ RESET — remove obsolete School Day schema.
# Do not run against the owner-managed development database without explicit authorization.
# Historical create migrations remain in db/migrate for Rails history.
class Ed207bpResetDropSchoolDay < ActiveRecord::Migration[8.0]
  def up
    if foreign_key_exists?(:timetable_calendars, :school_day_structures)
      remove_foreign_key :timetable_calendars, :school_day_structures
    end

    if column_exists?(:timetable_calendars, :school_day_structure_id)
      remove_column :timetable_calendars, :school_day_structure_id, :uuid
    end

    drop_table :school_day_insight_dismissals, if_exists: true
    drop_table :school_day_activities, if_exists: true
    drop_table :school_day_date_exceptions, if_exists: true
    drop_table :school_day_assignments, if_exists: true
    drop_table :school_day_guided_sessions, if_exists: true
    drop_table :school_day_revisions, if_exists: true
    drop_table :school_day_structures, if_exists: true
    drop_table :school_day_templates, if_exists: true
  end

  def down
    raise ActiveRecord::IrreversibleMigration,
          "ED2-07B+ RESET deliberately removed School Day schema. Restore from backup; do not recreate via rollback."
  end
end
