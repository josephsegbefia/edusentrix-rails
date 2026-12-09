# frozen_string_literal: true

class Ed204InstitutionalWorkspace < ActiveRecord::Migration[8.1]
  def up
    change_table :schools, bulk: true do |t|
      t.string :contact_email
      t.string :contact_phone_e164
      t.string :contact_address
      t.jsonb :branding_preferences, null: false, default: {}
      t.jsonb :solution_interests, null: false, default: []
      t.uuid :logo_institutional_file_id
    end

    add_foreign_key :schools, :institutional_files, column: :logo_institutional_file_id, on_delete: :nullify
    add_index :schools, :logo_institutional_file_id

    change_table :campuses, bulk: true do |t|
      t.string :contact_phone_e164
      t.string :contact_email
      t.string :address_line
    end

    change_table :organisations, bulk: true do |t|
      t.string :contact_email
      t.string :contact_phone_e164
      t.jsonb :preferences, null: false, default: {}
    end

    # Expand commercial solution keys for catalogue / entitlement fixtures.
    remove_check_constraint :solution_entitlements, name: "solution_entitlements_solution_key_allowed", if_exists: true
    execute <<~SQL.squish
      ALTER TABLE solution_entitlements
      DROP CONSTRAINT IF EXISTS solution_entitlements_solution_key_allowed
    SQL

    add_check_constraint :solution_entitlements,
      "solution_key::text = ANY (ARRAY[" \
      "'timetable'::character varying, " \
      "'finance'::character varying, " \
      "'academics'::character varying, " \
      "'connect'::character varying, " \
      "'admissions'::character varying, " \
      "'attendance'::character varying, " \
      "'teaching'::character varying, " \
      "'workforce'::character varying, " \
      "'library'::character varying, " \
      "'commerce'::character varying, " \
      "'learn'::character varying, " \
      "'intelligence'::character varying, " \
      "'commercial'::character varying" \
      "]::text[])",
      name: "solution_entitlements_solution_key_allowed"
  end

  def down
    remove_foreign_key :schools, column: :logo_institutional_file_id
    remove_index :schools, :logo_institutional_file_id

    change_table :schools, bulk: true do |t|
      t.remove :contact_email, :contact_phone_e164, :contact_address,
               :branding_preferences, :solution_interests, :logo_institutional_file_id
    end

    change_table :campuses, bulk: true do |t|
      t.remove :contact_phone_e164, :contact_email, :address_line
    end

    change_table :organisations, bulk: true do |t|
      t.remove :contact_email, :contact_phone_e164, :preferences
    end
  end
end
