# frozen_string_literal: true

# ED2-07B+ refinement — explicit operating-window boundaries on revisions.
# Additive and nullable: existing opens_at_local / closes_at_local keep their
# established meaning as the premises operating window. Null optionals inherit.
class Ed207bpOperatingWindows < ActiveRecord::Migration[8.1]
  def change
    change_table :school_day_revisions, bulk: true do |t|
      t.string :arrival_from_local
      t.string :arrival_deadline_local
      t.string :activities_start_at_local
      t.string :activities_end_at_local
      t.string :dismissal_until_local
      t.jsonb :operating_window_meta, null: false, default: {}
    end
  end
end
