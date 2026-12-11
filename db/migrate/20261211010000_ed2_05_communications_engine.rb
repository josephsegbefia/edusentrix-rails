# frozen_string_literal: true

# ED2-05B–G shared communications engine: lifecycle, templates, preferences,
# suppressions, receipts, and usage metering. Additive only — no owner data reset.
class Ed205CommunicationsEngine < ActiveRecord::Migration[8.1]
  def up
    # Expand delivery ledger lifecycle / channels without dropping historical rows.
    remove_check_constraint :communication_deliveries, name: "communication_deliveries_status_allowed"
    remove_check_constraint :communication_deliveries, name: "communication_deliveries_channel_sms"

    change_table :communication_deliveries, bulk: true do |t|
      t.string :provider
      t.string :provider_message_id
      t.string :failure_class
      t.string :operation_key
      t.string :source_solution
      t.integer :attempt_count, null: false, default: 0
      t.integer :max_attempts, null: false, default: 8
      t.datetime :available_at
      t.datetime :scheduled_for
      t.datetime :processing_at
      t.datetime :terminal_at
      t.datetime :cancelled_at
      t.text :body_ciphertext
      t.string :template_version
      t.uuid :campus_id
      t.uuid :actor_id
      t.string :last_error
    end

    add_check_constraint :communication_deliveries,
                         "channel IN ('sms', 'email', 'in_app')",
                         name: "communication_deliveries_channel_allowed"
    add_check_constraint :communication_deliveries,
                         "status IN ('pending','scheduled','queued','processing','simulated','suppressed','cancelled','sandbox_accepted','accepted','delivered','failed','undeliverable','unknown')",
                         name: "communication_deliveries_status_allowed"

    add_index :communication_deliveries, :provider_message_id
    add_index :communication_deliveries, :operation_key
    add_index :communication_deliveries, :available_at
    add_index :communication_deliveries, :status
    add_index :communication_deliveries, :campus_id

    create_table :communication_templates, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.string :key, null: false
      t.integer :version, null: false, default: 1
      t.string :channel, null: false
      t.string :category, null: false
      t.string :protection, null: false, default: "platform"
      t.string :locale, null: false, default: "en"
      t.string :subject_template
      t.text :body_template, null: false
      t.jsonb :variable_allowlist, null: false, default: []
      t.boolean :active, null: false, default: true
      t.uuid :organisation_id
      t.uuid :school_id
      t.timestamps
    end
    add_index :communication_templates, [ :key, :version, :channel, :locale ], unique: true, name: "index_communication_templates_identity"
    add_check_constraint :communication_templates,
                         "protection IN ('platform','authentication','institutional','school_custom','commercial')",
                         name: "communication_templates_protection_allowed"
    add_check_constraint :communication_templates,
                         "category IN ('platform_essential','transactional_institutional','commercial_optional')",
                         name: "communication_templates_category_allowed"

    create_table :communication_preferences, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.uuid :user_id
      t.uuid :organisation_id, null: false
      t.uuid :school_id
      t.string :destination
      t.string :channel, null: false
      t.string :category, null: false
      t.boolean :opted_in, null: false, default: true
      t.datetime :changed_at, null: false
      t.string :change_source, null: false, default: "system"
      t.timestamps
    end
    add_index :communication_preferences,
              [ :organisation_id, :school_id, :user_id, :destination, :channel, :category ],
              unique: true,
              name: "index_communication_preferences_identity"

    create_table :communication_suppressions, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.string :channel, null: false
      t.string :destination, null: false
      t.uuid :organisation_id
      t.string :reason, null: false
      t.string :provider
      t.string :provider_event_id
      t.datetime :suppressed_at, null: false
      t.datetime :released_at
      t.uuid :released_by_id
      t.jsonb :metadata, null: false, default: {}
      t.timestamps
    end
    add_index :communication_suppressions, [ :channel, :destination, :organisation_id ],
              name: "index_communication_suppressions_lookup"
    add_index :communication_suppressions, :provider_event_id, unique: true, where: "provider_event_id IS NOT NULL"

    create_table :communication_delivery_receipts, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.uuid :communication_delivery_id, null: false
      t.string :event_type, null: false
      t.string :provider, null: false
      t.string :provider_event_id
      t.string :provider_message_id
      t.datetime :occurred_at, null: false
      t.jsonb :payload, null: false, default: {}
      t.string :verification_status, null: false, default: "unverified"
      t.datetime :created_at, null: false, default: -> { "CURRENT_TIMESTAMP" }
    end
    add_index :communication_delivery_receipts, :communication_delivery_id
    add_index :communication_delivery_receipts, [ :provider, :provider_event_id ],
              unique: true, where: "provider_event_id IS NOT NULL",
              name: "index_communication_delivery_receipts_provider_event"
    add_foreign_key :communication_delivery_receipts, :communication_deliveries

    create_table :communication_usage_records, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.uuid :organisation_id, null: false
      t.uuid :school_id
      t.uuid :communication_delivery_id
      t.string :source_solution, null: false, default: "core"
      t.string :channel, null: false
      t.string :provider
      t.string :category, null: false
      t.string :measurement_class, null: false, default: "estimated"
      t.decimal :units, precision: 12, scale: 4, null: false, default: 1
      t.decimal :provider_cost, precision: 12, scale: 4
      t.string :currency
      t.boolean :billing_eligible, null: false, default: false
      t.string :correlation_id
      t.string :idempotency_key
      t.datetime :recorded_at, null: false
      t.timestamps
    end
    add_index :communication_usage_records, :organisation_id
    add_index :communication_usage_records, :communication_delivery_id
    add_index :communication_usage_records, :idempotency_key, unique: true, where: "idempotency_key IS NOT NULL"
    add_check_constraint :communication_usage_records,
                         "measurement_class IN ('estimated','measured','provider_confirmed_usage','provider_confirmed_cost','unknown_cost')",
                         name: "communication_usage_measurement_class_allowed"
  end

  def down
    drop_table :communication_usage_records
    drop_table :communication_delivery_receipts
    drop_table :communication_suppressions
    drop_table :communication_preferences
    drop_table :communication_templates

    remove_index :communication_deliveries, :provider_message_id, if_exists: true
    remove_index :communication_deliveries, :operation_key, if_exists: true
    remove_index :communication_deliveries, :available_at, if_exists: true
    remove_index :communication_deliveries, :status, if_exists: true
    remove_index :communication_deliveries, :campus_id, if_exists: true

    remove_check_constraint :communication_deliveries, name: "communication_deliveries_status_allowed"
    remove_check_constraint :communication_deliveries, name: "communication_deliveries_channel_allowed"

    change_table :communication_deliveries, bulk: true do |t|
      t.remove :provider, :provider_message_id, :failure_class, :operation_key, :source_solution,
               :attempt_count, :max_attempts, :available_at, :scheduled_for, :processing_at,
               :terminal_at, :cancelled_at, :body_ciphertext, :template_version, :campus_id,
               :actor_id, :last_error
    end

    add_check_constraint :communication_deliveries,
                         "channel::text = 'sms'::text",
                         name: "communication_deliveries_channel_sms"
    add_check_constraint :communication_deliveries,
                         "status::text = ANY (ARRAY['simulated'::character varying::text, 'suppressed'::character varying::text, 'sandbox_accepted'::character varying::text, 'accepted'::character varying::text, 'failed'::character varying::text])",
                         name: "communication_deliveries_status_allowed"
  end
end
