# frozen_string_literal: true

class CreateInstitutionalHierarchy < ActiveRecord::Migration[8.1]
  def change
    create_table :organisations, id: :uuid do |t|
      t.string :display_name, null: false
      t.string :legal_name
      t.string :status, null: false, default: "active"
      t.string :country_code, null: false, limit: 2
      t.string :default_timezone, null: false, default: "UTC"
      t.timestamps
    end

    add_index :organisations, :status
    add_index :organisations, :country_code
    add_foreign_key :organisations, :country_configurations, column: :country_code, primary_key: :country_code
    add_check_constraint :organisations,
      "status IN ('active', 'suspended', 'archived')",
      name: "organisations_status_allowed"
    add_check_constraint :organisations,
      "char_length(btrim(display_name)) > 0",
      name: "organisations_display_name_present"

    create_table :schools, id: :uuid do |t|
      t.references :organisation, null: false, type: :uuid, foreign_key: true
      t.string :display_name, null: false
      t.string :status, null: false, default: "active"
      t.string :school_classification, null: false, default: "other"
      t.string :country_code, null: false, limit: 2
      t.string :timezone, null: false, default: "UTC"
      t.timestamps
    end

    add_index :schools, [ :organisation_id, :id ], unique: true, name: "index_schools_on_organisation_id_and_id"
    add_index :schools, :status
    add_foreign_key :schools, :country_configurations, column: :country_code, primary_key: :country_code
    add_check_constraint :schools,
      "status IN ('active', 'suspended', 'archived')",
      name: "schools_status_allowed"
    add_check_constraint :schools,
      "school_classification IN ('early_childhood', 'primary', 'secondary', 'mixed', 'other')",
      name: "schools_classification_allowed"
    add_check_constraint :schools,
      "char_length(btrim(display_name)) > 0",
      name: "schools_display_name_present"

    create_table :campuses, id: :uuid do |t|
      t.uuid :organisation_id, null: false
      t.uuid :school_id, null: false
      t.string :display_name, null: false
      t.string :status, null: false, default: "active"
      t.string :location_label
      t.timestamps
    end

    add_index :campuses, [ :school_id, :id ], unique: true, name: "index_campuses_on_school_id_and_id"
    add_index :campuses, :organisation_id
    add_index :campuses, :status
    add_foreign_key :campuses, :organisations
    add_foreign_key :campuses, :schools
    # Composite FK keeps campus organisation ancestry consistent with its school.
    add_foreign_key :campuses, :schools,
      column: [ :school_id, :organisation_id ],
      primary_key: [ :id, :organisation_id ],
      name: "fk_campuses_school_organisation_ancestry"
    add_check_constraint :campuses,
      "status IN ('active', 'suspended', 'archived')",
      name: "campuses_status_allowed"
    add_check_constraint :campuses,
      "char_length(btrim(display_name)) > 0",
      name: "campuses_display_name_present"
  end
end
