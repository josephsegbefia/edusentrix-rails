# frozen_string_literal: true

class CreateAuthenticationFoundation < ActiveRecord::Migration[8.1]
  OTP_PURPOSES = "'registration','sign_in','invitation_accept','step_up'".freeze
  OTP_STATUSES = "'pending','consumed','expired','locked'".freeze
  INVITATION_STATUSES = "'pending','accepted','expired','revoked'".freeze
  DELIVERY_STATUSES = "'simulated','suppressed'".freeze
  ROLE_KEYS = "'organisation_owner','school_owner','school_administrator'," \
    "'bursar','teacher','admissions_officer','librarian','general_staff'," \
    "'parent_guardian','student','independent_learner'".freeze
  E164_SQL = "destination_e164 ~ '^[+][1-9][0-9]{7,14}$'"

  def change
    create_table :otp_challenges, id: :uuid do |t|
      t.string :purpose, null: false
      t.string :destination_e164, null: false
      t.string :country_code, null: false
      t.string :code_digest, null: false
      t.references :user, type: :uuid, foreign_key: true
      t.integer :attempt_count, null: false, default: 0
      t.integer :max_attempts, null: false, default: 5
      t.datetime :expires_at, null: false
      t.datetime :consumed_at
      t.datetime :last_sent_at, null: false
      t.string :request_ip
      t.string :user_agent_digest
      t.string :status, null: false, default: "pending"
      t.string :correlation_id
      t.timestamps
    end

    add_index :otp_challenges, [ :destination_e164, :purpose, :status ], name: "index_otp_challenges_destination_purpose_status"
    add_index :otp_challenges, :correlation_id
    add_index :otp_challenges, :expires_at
    add_check_constraint :otp_challenges,
      "purpose IN (#{OTP_PURPOSES})",
      name: "otp_challenges_purpose_allowed"
    add_check_constraint :otp_challenges,
      "status IN (#{OTP_STATUSES})",
      name: "otp_challenges_status_allowed"
    add_check_constraint :otp_challenges,
      E164_SQL,
      name: "otp_challenges_destination_e164_format"
    add_check_constraint :otp_challenges,
      "char_length(btrim(country_code)) = 2",
      name: "otp_challenges_country_code_iso2"
    add_check_constraint :otp_challenges,
      "attempt_count >= 0 AND max_attempts > 0",
      name: "otp_challenges_attempt_bounds"
    add_check_constraint :otp_challenges,
      "(consumed_at IS NULL) OR (status = 'consumed')",
      name: "otp_challenges_consumed_status_shape"

    create_table :auth_sessions, id: :uuid do |t|
      t.references :user, null: false, type: :uuid, foreign_key: true
      t.string :token_digest, null: false
      t.references :membership, type: :uuid, foreign_key: true
      t.string :ip
      t.string :user_agent_digest
      t.datetime :expires_at, null: false
      t.datetime :revoked_at
      t.datetime :last_seen_at, null: false
      t.datetime :absolute_expires_at, null: false
      t.timestamps
    end

    add_index :auth_sessions, :token_digest, unique: true, name: "index_auth_sessions_on_token_digest_unique"
    add_index :auth_sessions, [ :user_id, :revoked_at ], name: "index_auth_sessions_user_revoked"
    add_index :auth_sessions, :expires_at
    add_check_constraint :auth_sessions,
      "expires_at <= absolute_expires_at",
      name: "auth_sessions_expiry_order"
    add_check_constraint :auth_sessions,
      "(revoked_at IS NULL) OR (revoked_at >= created_at)",
      name: "auth_sessions_revoked_after_create"

    create_table :invitations, id: :uuid do |t|
      t.uuid :organisation_id, null: false
      t.uuid :school_id
      t.uuid :campus_id
      t.references :invited_by, null: false, type: :uuid, foreign_key: { to_table: :users }
      t.string :destination_e164, null: false
      t.string :role_key, null: false
      t.string :token_digest, null: false
      t.string :status, null: false, default: "pending"
      t.string :scope_type, null: false
      t.datetime :expires_at, null: false
      t.datetime :accepted_at
      t.datetime :revoked_at
      t.references :accepted_by, type: :uuid, foreign_key: { to_table: :users }
      t.timestamps
    end

    add_index :invitations, :token_digest, unique: true, name: "index_invitations_on_token_digest_unique"
    add_index :invitations, :organisation_id
    add_index :invitations, :school_id
    add_index :invitations, :campus_id
    add_index :invitations, [ :destination_e164, :status ], name: "index_invitations_destination_status"
    add_index :invitations, :status
    add_foreign_key :invitations, :organisations
    add_foreign_key :invitations, :schools, column: :school_id
    add_foreign_key :invitations, :campuses, column: :campus_id
    add_foreign_key :invitations, :schools,
      column: [ :school_id, :organisation_id ],
      primary_key: [ :id, :organisation_id ],
      name: "fk_invitations_school_organisation_ancestry"
    add_foreign_key :invitations, :campuses,
      column: [ :campus_id, :school_id ],
      primary_key: [ :id, :school_id ],
      name: "fk_invitations_campus_school_ancestry"
    add_check_constraint :invitations,
      "scope_type IN ('organisation', 'school', 'campus')",
      name: "invitations_scope_type_allowed"
    add_check_constraint :invitations,
      "status IN (#{INVITATION_STATUSES})",
      name: "invitations_status_allowed"
    add_check_constraint :invitations,
      "role_key IN (#{ROLE_KEYS})",
      name: "invitations_role_key_allowed"
    add_check_constraint :invitations,
      E164_SQL,
      name: "invitations_destination_e164_format"
    add_check_constraint :invitations,
      "(scope_type = 'organisation' AND school_id IS NULL AND campus_id IS NULL) OR " \
      "(scope_type = 'school' AND school_id IS NOT NULL AND campus_id IS NULL) OR " \
      "(scope_type = 'campus' AND school_id IS NOT NULL AND campus_id IS NOT NULL)",
      name: "invitations_scope_shape"
    add_check_constraint :invitations,
      "(accepted_at IS NULL) OR (status = 'accepted')",
      name: "invitations_accepted_status_shape"
    add_check_constraint :invitations,
      "(revoked_at IS NULL) OR (status = 'revoked')",
      name: "invitations_revoked_status_shape"

    create_table :onboarding_drafts, id: :uuid do |t|
      t.references :user, null: false, type: :uuid, foreign_key: true, index: { unique: true }
      t.string :current_step, null: false
      t.jsonb :payload, null: false, default: {}
      t.datetime :completed_at
      t.timestamps
    end

    add_check_constraint :onboarding_drafts,
      "char_length(btrim(current_step)) > 0",
      name: "onboarding_drafts_current_step_present"

    create_table :communication_deliveries, id: :uuid do |t|
      t.string :channel, null: false, default: "sms"
      t.string :destination, null: false
      t.string :template_key, null: false
      t.string :status, null: false
      t.jsonb :metadata, null: false, default: {}
      t.text :secure_payload
      t.datetime :created_at, null: false, default: -> { "CURRENT_TIMESTAMP" }
    end

    add_index :communication_deliveries, [ :destination, :created_at ], name: "index_communication_deliveries_destination_created"
    add_index :communication_deliveries, :template_key
    add_index :communication_deliveries, :created_at
    add_check_constraint :communication_deliveries,
      "channel = 'sms'",
      name: "communication_deliveries_channel_sms"
    add_check_constraint :communication_deliveries,
      "status IN (#{DELIVERY_STATUSES})",
      name: "communication_deliveries_status_allowed"
  end
end