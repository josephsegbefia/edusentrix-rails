# frozen_string_literal: true

class CreateIdentityAndAuthorization < ActiveRecord::Migration[8.1]
  def change
    create_table :users, id: :uuid do |t|
      t.string :display_name, null: false
      t.string :status, null: false, default: "active"
      t.string :primary_email
      t.string :primary_phone_e164
      t.datetime :email_verified_at
      t.datetime :phone_verified_at
      t.boolean :platform_operator, null: false, default: false
      t.timestamps
    end

    add_index :users, :primary_email, unique: true, where: "primary_email IS NOT NULL", name: "index_users_on_primary_email_unique"
    add_index :users, :primary_phone_e164, unique: true, where: "primary_phone_e164 IS NOT NULL", name: "index_users_on_primary_phone_unique"
    add_index :users, :status
    add_check_constraint :users,
      "status IN ('active', 'suspended', 'archived')",
      name: "users_status_allowed"
    add_check_constraint :users,
      "char_length(btrim(display_name)) > 0",
      name: "users_display_name_present"
    add_check_constraint :users,
      "primary_phone_e164 IS NULL OR primary_phone_e164 ~ '^\\+[1-9][0-9]{7,14}$'",
      name: "users_phone_e164_format"
    add_check_constraint :users,
      "(email_verified_at IS NULL) OR (primary_email IS NOT NULL)",
      name: "users_email_verified_requires_email"
    add_check_constraint :users,
      "(phone_verified_at IS NULL) OR (primary_phone_e164 IS NOT NULL)",
      name: "users_phone_verified_requires_phone"

    create_table :memberships, id: :uuid do |t|
      t.references :user, null: false, type: :uuid, foreign_key: true
      t.uuid :organisation_id, null: false
      t.uuid :school_id
      t.uuid :campus_id
      t.string :scope_type, null: false
      t.string :status, null: false, default: "active"
      t.datetime :invited_at
      t.datetime :activated_at
      t.datetime :suspended_at
      t.datetime :revoked_at
      t.timestamps
    end

    # Partial uniques — PostgreSQL treats NULLs as distinct in plain unique indexes.
    add_index :memberships, [ :user_id, :organisation_id ],
      unique: true,
      where: "scope_type = 'organisation'",
      name: "index_memberships_unique_organisation_scope"
    add_index :memberships, [ :user_id, :school_id ],
      unique: true,
      where: "scope_type = 'school'",
      name: "index_memberships_unique_school_scope"
    add_index :memberships, [ :user_id, :campus_id ],
      unique: true,
      where: "scope_type = 'campus'",
      name: "index_memberships_unique_campus_scope"
    add_index :memberships, :organisation_id
    add_index :memberships, :school_id
    add_index :memberships, :campus_id
    add_index :memberships, :status
    add_foreign_key :memberships, :organisations
    add_foreign_key :memberships, :schools, column: :school_id
    add_foreign_key :memberships, :campuses, column: :campus_id
    add_foreign_key :memberships, :schools,
      column: [ :school_id, :organisation_id ],
      primary_key: [ :id, :organisation_id ],
      name: "fk_memberships_school_organisation_ancestry"
    add_foreign_key :memberships, :campuses,
      column: [ :campus_id, :school_id ],
      primary_key: [ :id, :school_id ],
      name: "fk_memberships_campus_school_ancestry"

    add_check_constraint :memberships,
      "scope_type IN ('organisation', 'school', 'campus')",
      name: "memberships_scope_type_allowed"
    add_check_constraint :memberships,
      "status IN ('active', 'invited', 'suspended', 'revoked')",
      name: "memberships_status_allowed"
    add_check_constraint :memberships,
      "(scope_type = 'organisation' AND school_id IS NULL AND campus_id IS NULL) OR " \
      "(scope_type = 'school' AND school_id IS NOT NULL AND campus_id IS NULL) OR " \
      "(scope_type = 'campus' AND school_id IS NOT NULL AND campus_id IS NOT NULL)",
      name: "memberships_scope_shape"

    create_table :role_assignments, id: :uuid do |t|
      t.references :membership, null: false, type: :uuid, foreign_key: true
      t.string :role_key, null: false
      t.timestamps
    end

    add_index :role_assignments, [ :membership_id, :role_key ], unique: true, name: "index_role_assignments_unique"
    # Platform authority is user.platform_operator (separate tenancy plane), not a school membership role.
    add_check_constraint :role_assignments,
      "role_key IN (" \
        "'organisation_owner','school_owner','school_administrator'," \
        "'bursar','teacher','admissions_officer','librarian','general_staff'," \
        "'parent_guardian','student','independent_learner'" \
      ")",
      name: "role_assignments_role_key_allowed"

    create_table :permission_overrides, id: :uuid do |t|
      t.references :membership, null: false, type: :uuid, foreign_key: true
      t.string :permission_key, null: false
      t.string :effect, null: false
      t.timestamps
    end

    add_index :permission_overrides, [ :membership_id, :permission_key ], unique: true, name: "index_permission_overrides_unique"
    add_check_constraint :permission_overrides,
      "effect IN ('grant', 'revoke')",
      name: "permission_overrides_effect_allowed"
  end
end
