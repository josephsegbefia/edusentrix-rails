# frozen_string_literal: true

class CreateSolutionEntitlements < ActiveRecord::Migration[8.1]
  def change
    create_table :solution_entitlements, id: :uuid do |t|
      t.uuid :organisation_id, null: false
      t.uuid :school_id
      t.string :solution_key, null: false
      t.string :status, null: false, default: "active"
      t.timestamps
    end

    add_index :solution_entitlements, [ :organisation_id, :solution_key ],
      unique: true,
      where: "school_id IS NULL",
      name: "index_solution_entitlements_unique_org_scope"
    add_index :solution_entitlements, [ :school_id, :solution_key ],
      unique: true,
      where: "school_id IS NOT NULL",
      name: "index_solution_entitlements_unique_school_scope"
    add_index :solution_entitlements, :status
    add_foreign_key :solution_entitlements, :organisations
    add_foreign_key :solution_entitlements, :schools
    add_foreign_key :solution_entitlements, :schools,
      column: [ :school_id, :organisation_id ],
      primary_key: [ :id, :organisation_id ],
      name: "fk_solution_entitlements_school_organisation_ancestry"
    add_check_constraint :solution_entitlements,
      "status IN ('active', 'suspended', 'expired')",
      name: "solution_entitlements_status_allowed"
    add_check_constraint :solution_entitlements,
      "solution_key IN ('finance','timetable','academics','connect','attendance','admissions','learn','commercial')",
      name: "solution_entitlements_solution_key_allowed"
  end
end
