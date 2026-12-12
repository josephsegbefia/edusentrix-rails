# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_12_120000) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "btree_gist"
  enable_extension "pg_catalog.plpgsql"
  enable_extension "pgcrypto"

  create_table "academic_periods", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "organisation_id", null: false
    t.uuid "school_id", null: false
    t.uuid "academic_year_id", null: false
    t.string "name", null: false
    t.string "period_kind", default: "custom", null: false
    t.integer "position", default: 1, null: false
    t.date "starts_on", null: false
    t.date "ends_on", null: false
    t.string "status", default: "planned", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["academic_year_id", "name"], name: "index_academic_periods_on_academic_year_id_and_name", unique: true
    t.index ["academic_year_id"], name: "index_academic_periods_on_academic_year_id"
    t.index ["organisation_id"], name: "index_academic_periods_on_organisation_id"
    t.index ["school_id", "status"], name: "index_academic_periods_on_school_id_and_status"
    t.index ["school_id"], name: "index_academic_periods_on_school_id"
    t.check_constraint "ends_on >= starts_on", name: "academic_periods_date_order"
    t.check_constraint "period_kind::text = ANY (ARRAY['term'::character varying, 'semester'::character varying, 'custom'::character varying]::text[])", name: "academic_periods_kind_allowed"
    t.check_constraint "status::text = ANY (ARRAY['planned'::character varying, 'current'::character varying, 'completed'::character varying, 'archived'::character varying]::text[])", name: "academic_periods_status_allowed"
  end

  create_table "academic_years", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "organisation_id", null: false
    t.uuid "school_id", null: false
    t.string "name", null: false
    t.date "starts_on", null: false
    t.date "ends_on", null: false
    t.string "status", default: "draft", null: false
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["id", "organisation_id"], name: "index_academic_years_on_id_and_organisation_id", unique: true
    t.index ["id", "school_id"], name: "index_academic_years_on_id_and_school_id", unique: true
    t.index ["organisation_id"], name: "index_academic_years_on_organisation_id"
    t.index ["school_id", "name"], name: "index_academic_years_on_school_id_and_name", unique: true
    t.index ["school_id", "status"], name: "index_academic_years_on_school_id_and_status"
    t.index ["school_id"], name: "index_academic_years_on_school_id"
    t.check_constraint "ends_on >= starts_on", name: "academic_years_date_order"
    t.check_constraint "status::text = ANY (ARRAY['draft'::character varying, 'active'::character varying, 'archived'::character varying]::text[])", name: "academic_years_status_allowed"
  end

  create_table "active_storage_attachments", force: :cascade do |t|
    t.string "name", null: false
    t.string "record_type", null: false
    t.string "record_id", null: false
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.string "key", null: false
    t.string "filename", null: false
    t.string "content_type"
    t.text "metadata"
    t.string "service_name", null: false
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.datetime "created_at", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "audit_events", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "actor_id"
    t.uuid "organisation_id"
    t.uuid "school_id"
    t.uuid "campus_id"
    t.string "action", null: false
    t.string "resource_type", null: false
    t.uuid "resource_id"
    t.string "correlation_id"
    t.string "request_id"
    t.string "outcome", default: "success", null: false
    t.jsonb "metadata", default: {}, null: false
    t.datetime "occurred_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["actor_id"], name: "index_audit_events_on_actor_id"
    t.index ["occurred_at"], name: "index_audit_events_on_occurred_at"
    t.index ["organisation_id"], name: "index_audit_events_on_organisation_id"
    t.index ["resource_type", "resource_id"], name: "index_audit_events_on_resource_type_and_resource_id"
    t.index ["school_id"], name: "index_audit_events_on_school_id"
    t.check_constraint "outcome::text = ANY (ARRAY['success'::character varying::text, 'failure'::character varying::text, 'rejected'::character varying::text])", name: "audit_events_outcome_allowed"
  end

  create_table "auth_sessions", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "user_id", null: false
    t.string "token_digest", null: false
    t.uuid "membership_id"
    t.string "ip"
    t.string "user_agent_digest"
    t.datetime "expires_at", null: false
    t.datetime "revoked_at"
    t.datetime "last_seen_at", null: false
    t.datetime "absolute_expires_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["expires_at"], name: "index_auth_sessions_on_expires_at"
    t.index ["membership_id"], name: "index_auth_sessions_on_membership_id"
    t.index ["token_digest"], name: "index_auth_sessions_on_token_digest_unique", unique: true
    t.index ["user_id", "revoked_at"], name: "index_auth_sessions_user_revoked"
    t.index ["user_id"], name: "index_auth_sessions_on_user_id"
    t.check_constraint "expires_at <= absolute_expires_at", name: "auth_sessions_expiry_order"
    t.check_constraint "revoked_at IS NULL OR revoked_at >= created_at", name: "auth_sessions_revoked_after_create"
  end

  create_table "background_tasks", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "task_type", null: false
    t.string "status", default: "queued", null: false
    t.uuid "organisation_id"
    t.uuid "school_id"
    t.uuid "actor_id"
    t.string "correlation_id"
    t.string "queue_name", default: "default", null: false
    t.string "active_job_id"
    t.integer "progress_percent"
    t.string "progress_stage"
    t.boolean "progress_measurable", default: false, null: false
    t.jsonb "input_payload", default: {}, null: false
    t.jsonb "result_payload", default: {}, null: false
    t.text "error_message"
    t.datetime "queued_at", null: false
    t.datetime "started_at"
    t.datetime "completed_at"
    t.datetime "cancelled_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["actor_id"], name: "index_background_tasks_on_actor_id"
    t.index ["organisation_id"], name: "index_background_tasks_on_organisation_id"
    t.index ["school_id"], name: "index_background_tasks_on_school_id"
    t.index ["status"], name: "index_background_tasks_on_status"
    t.index ["task_type"], name: "index_background_tasks_on_task_type"
    t.check_constraint "progress_percent IS NULL OR progress_percent >= 0 AND progress_percent <= 100", name: "background_tasks_progress_range"
    t.check_constraint "status::text = ANY (ARRAY['queued'::character varying::text, 'running'::character varying::text, 'completed'::character varying::text, 'failed'::character varying::text, 'cancelled'::character varying::text])", name: "background_tasks_status_allowed"
  end

  create_table "campuses", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "organisation_id", null: false
    t.uuid "school_id", null: false
    t.string "display_name", null: false
    t.string "status", default: "active", null: false
    t.string "location_label"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "demo_key"
    t.string "contact_phone_e164"
    t.string "contact_email"
    t.string "address_line"
    t.index ["demo_key"], name: "index_campuses_on_demo_key", unique: true, where: "(demo_key IS NOT NULL)"
    t.index ["id", "organisation_id"], name: "index_campuses_on_id_and_organisation_id", unique: true
    t.index ["organisation_id"], name: "index_campuses_on_organisation_id"
    t.index ["school_id", "id"], name: "index_campuses_on_school_id_and_id", unique: true
    t.index ["status"], name: "index_campuses_on_status"
    t.check_constraint "char_length(btrim(display_name::text)) > 0", name: "campuses_display_name_present"
    t.check_constraint "status::text = ANY (ARRAY['active'::character varying::text, 'suspended'::character varying::text, 'archived'::character varying::text])", name: "campuses_status_allowed"
  end

  create_table "class_placements", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "organisation_id", null: false
    t.uuid "school_id", null: false
    t.uuid "enrolment_id", null: false
    t.uuid "class_section_id", null: false
    t.string "status", default: "current", null: false
    t.date "placed_on", null: false
    t.date "ended_on"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["class_section_id"], name: "index_class_placements_on_class_section_id"
    t.index ["enrolment_id", "class_section_id", "placed_on"], name: "index_class_placements_unique_placement", unique: true
    t.index ["enrolment_id", "status"], name: "index_class_placements_on_enrolment_id_and_status"
    t.index ["enrolment_id"], name: "index_class_placements_on_enrolment_id"
    t.index ["organisation_id"], name: "index_class_placements_on_organisation_id"
    t.index ["school_id"], name: "index_class_placements_on_school_id"
    t.check_constraint "status::text = ANY (ARRAY['current'::character varying, 'historical'::character varying, 'archived'::character varying]::text[])", name: "class_placements_status_allowed"
  end

  create_table "class_sections", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "organisation_id", null: false
    t.uuid "school_id", null: false
    t.uuid "campus_id", null: false
    t.uuid "academic_year_id", null: false
    t.uuid "education_level_id", null: false
    t.uuid "class_teacher_staff_member_id"
    t.string "name", null: false
    t.string "section_label"
    t.integer "capacity"
    t.string "status", default: "active", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["academic_year_id", "campus_id", "name"], name: "index_class_sections_on_year_campus_name", unique: true
    t.index ["academic_year_id"], name: "index_class_sections_on_academic_year_id"
    t.index ["campus_id"], name: "index_class_sections_on_campus_id"
    t.index ["education_level_id"], name: "index_class_sections_on_education_level_id"
    t.index ["id", "organisation_id"], name: "index_class_sections_on_id_and_organisation_id", unique: true
    t.index ["id", "school_id"], name: "index_class_sections_on_id_and_school_id", unique: true
    t.index ["organisation_id"], name: "index_class_sections_on_organisation_id"
    t.index ["school_id"], name: "index_class_sections_on_school_id"
    t.check_constraint "capacity IS NULL OR capacity > 0", name: "class_sections_capacity_positive"
    t.check_constraint "status::text = ANY (ARRAY['active'::character varying, 'archived'::character varying]::text[])", name: "class_sections_status_allowed"
  end

  create_table "commercial_allowance_policies", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "code", null: false
    t.string "name", null: false
    t.string "status", default: "draft", null: false
    t.string "scope", default: "core_free", null: false
    t.jsonb "limits", default: {}, null: false
    t.boolean "unlimited", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["code"], name: "index_commercial_allowance_policies_on_code", unique: true
  end

  create_table "commercial_billing_accounts", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "organisation_id", null: false
    t.uuid "school_id"
    t.string "currency", limit: 3, default: "GHS", null: false
    t.string "market_code", default: "GH", null: false
    t.string "status", default: "active", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["organisation_id", "school_id"], name: "index_commercial_billing_accounts_scope", unique: true
  end

  create_table "commercial_bundles", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "code", null: false
    t.string "name", null: false
    t.string "status", default: "draft", null: false
    t.string "market_code"
    t.string "pricing_mode", default: "fixed", null: false
    t.bigint "fixed_amount_minor"
    t.string "currency", limit: 3
    t.decimal "percent_discount", precision: 5, scale: 2
    t.date "effective_from"
    t.date "effective_to"
    t.jsonb "solution_keys", default: [], null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["code"], name: "index_commercial_bundles_on_code", unique: true
  end

  create_table "commercial_invoices", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "billing_account_id", null: false
    t.uuid "organisation_id", null: false
    t.uuid "school_id"
    t.uuid "subscription_id"
    t.uuid "quote_id"
    t.string "invoice_number", null: false
    t.string "currency", limit: 3, null: false
    t.bigint "subtotal_minor", null: false
    t.bigint "discount_minor", default: 0, null: false
    t.bigint "tax_minor", default: 0, null: false
    t.bigint "total_minor", null: false
    t.bigint "amount_paid_minor", default: 0, null: false
    t.string "status", default: "draft", null: false
    t.datetime "finalized_at"
    t.datetime "due_at"
    t.jsonb "line_items", default: [], null: false
    t.jsonb "price_snapshots", default: [], null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["invoice_number"], name: "index_commercial_invoices_on_invoice_number", unique: true
  end

  create_table "commercial_payments", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "invoice_id", null: false
    t.uuid "organisation_id", null: false
    t.string "provider", null: false
    t.string "provider_reference"
    t.string "status", default: "initiated", null: false
    t.string "currency", limit: 3, null: false
    t.bigint "amount_minor", null: false
    t.string "environment", default: "test", null: false
    t.string "idempotency_key", null: false
    t.datetime "verified_at"
    t.jsonb "provider_payload", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["idempotency_key"], name: "index_commercial_payments_on_idempotency_key", unique: true
    t.index ["provider", "provider_reference"], name: "index_commercial_payments_on_provider_and_provider_reference", unique: true, where: "(provider_reference IS NOT NULL)"
  end

  create_table "commercial_price_books", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "code", null: false
    t.string "name", null: false
    t.string "market_code", null: false
    t.string "currency", limit: 3, null: false
    t.integer "version", default: 1, null: false
    t.string "status", default: "draft", null: false
    t.date "effective_from"
    t.date "effective_to"
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["code", "version"], name: "index_commercial_price_books_on_code_and_version", unique: true
    t.check_constraint "status::text = ANY (ARRAY['draft'::character varying, 'published'::character varying, 'retired'::character varying]::text[])", name: "commercial_price_books_status"
  end

  create_table "commercial_prices", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "price_book_id", null: false
    t.string "solution_key", null: false
    t.string "size_band", default: "up_to_200", null: false
    t.string "billing_interval", null: false
    t.integer "interval_count", default: 1, null: false
    t.bigint "unit_amount_minor", null: false
    t.string "pricing_model", default: "flat", null: false
    t.jsonb "metadata", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["price_book_id", "solution_key", "size_band", "billing_interval", "interval_count"], name: "index_commercial_prices_identity", unique: true
  end

  create_table "commercial_products", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "solution_key", null: false
    t.string "publication_status", default: "draft", null: false
    t.string "purchase_status", default: "unavailable", null: false
    t.string "regional_availability", default: "global", null: false
    t.jsonb "metadata", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["solution_key"], name: "index_commercial_products_on_solution_key", unique: true
    t.check_constraint "publication_status::text = ANY (ARRAY['draft'::character varying, 'published'::character varying, 'retired'::character varying]::text[])", name: "commercial_products_publication_status"
    t.check_constraint "purchase_status::text = ANY (ARRAY['unavailable'::character varying, 'discovery'::character varying, 'purchasable'::character varying]::text[])", name: "commercial_products_purchase_status"
  end

  create_table "commercial_promotions", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "code", null: false
    t.string "name", null: false
    t.string "status", default: "draft", null: false
    t.string "promotion_type", null: false
    t.decimal "percent_off", precision: 5, scale: 2
    t.bigint "amount_off_minor"
    t.string "currency", limit: 3
    t.integer "redemption_limit"
    t.integer "redemption_count", default: 0, null: false
    t.datetime "starts_at"
    t.datetime "ends_at"
    t.jsonb "eligibility", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["code"], name: "index_commercial_promotions_on_code", unique: true
  end

  create_table "commercial_quotes", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "billing_account_id", null: false
    t.uuid "organisation_id", null: false
    t.uuid "school_id"
    t.uuid "actor_id"
    t.uuid "price_book_id", null: false
    t.string "currency", limit: 3, null: false
    t.string "size_basis", null: false
    t.string "size_band", null: false
    t.integer "declared_size"
    t.integer "measured_size"
    t.integer "billable_size"
    t.string "billing_interval", null: false
    t.integer "interval_count", default: 1, null: false
    t.jsonb "line_items", default: [], null: false
    t.bigint "subtotal_minor", null: false
    t.bigint "discount_minor", default: 0, null: false
    t.bigint "tax_minor", default: 0, null: false
    t.bigint "total_minor", null: false
    t.string "status", default: "open", null: false
    t.datetime "expires_at", null: false
    t.string "idempotency_key"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["idempotency_key"], name: "index_commercial_quotes_on_idempotency_key", unique: true, where: "(idempotency_key IS NOT NULL)"
  end

  create_table "commercial_subscription_items", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "subscription_id", null: false
    t.string "solution_key", null: false
    t.bigint "unit_amount_minor", null: false
    t.string "currency", limit: 3, null: false
    t.string "billing_interval", null: false
    t.integer "quantity", default: 1, null: false
    t.uuid "price_id"
    t.jsonb "price_snapshot", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["subscription_id", "solution_key"], name: "index_commercial_subscription_items_unique", unique: true
  end

  create_table "commercial_subscriptions", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "billing_account_id", null: false
    t.uuid "organisation_id", null: false
    t.uuid "school_id"
    t.string "status", default: "pending_activation", null: false
    t.string "scope_type", default: "school", null: false
    t.datetime "current_period_start"
    t.datetime "current_period_end"
    t.datetime "cancel_at"
    t.datetime "canceled_at"
    t.datetime "trial_ends_at"
    t.uuid "source_quote_id"
    t.string "idempotency_key"
    t.jsonb "metadata", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["idempotency_key"], name: "index_commercial_subscriptions_on_idempotency_key", unique: true, where: "(idempotency_key IS NOT NULL)"
  end

  create_table "communication_deliveries", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "channel", default: "sms", null: false
    t.string "destination", null: false
    t.string "template_key", null: false
    t.string "status", null: false
    t.jsonb "metadata", default: {}, null: false
    t.text "secure_payload"
    t.datetime "created_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.uuid "organisation_id"
    t.uuid "school_id"
    t.string "category", default: "platform_essential", null: false
    t.string "source_type"
    t.uuid "source_id"
    t.string "correlation_id"
    t.string "idempotency_key"
    t.string "provider"
    t.string "provider_message_id"
    t.string "failure_class"
    t.string "operation_key"
    t.string "source_solution"
    t.integer "attempt_count", default: 0, null: false
    t.integer "max_attempts", default: 8, null: false
    t.datetime "available_at"
    t.datetime "scheduled_for"
    t.datetime "processing_at"
    t.datetime "terminal_at"
    t.datetime "cancelled_at"
    t.text "body_ciphertext"
    t.string "template_version"
    t.uuid "campus_id"
    t.uuid "actor_id"
    t.string "last_error"
    t.index ["available_at"], name: "index_communication_deliveries_on_available_at"
    t.index ["campus_id"], name: "index_communication_deliveries_on_campus_id"
    t.index ["category"], name: "index_communication_deliveries_on_category"
    t.index ["correlation_id"], name: "index_communication_deliveries_on_correlation_id"
    t.index ["created_at"], name: "index_communication_deliveries_on_created_at"
    t.index ["destination", "created_at"], name: "index_communication_deliveries_destination_created"
    t.index ["idempotency_key"], name: "index_communication_deliveries_on_idempotency_key", unique: true, where: "(idempotency_key IS NOT NULL)"
    t.index ["operation_key"], name: "index_communication_deliveries_on_operation_key"
    t.index ["organisation_id"], name: "index_communication_deliveries_on_organisation_id"
    t.index ["provider_message_id"], name: "index_communication_deliveries_on_provider_message_id"
    t.index ["school_id"], name: "index_communication_deliveries_on_school_id"
    t.index ["source_type", "source_id"], name: "index_communication_deliveries_on_source"
    t.index ["status"], name: "index_communication_deliveries_on_status"
    t.index ["template_key"], name: "index_communication_deliveries_on_template_key"
    t.check_constraint "category::text = ANY (ARRAY['platform_essential'::character varying, 'transactional_institutional'::character varying, 'commercial_optional'::character varying]::text[])", name: "communication_deliveries_category_allowed"
    t.check_constraint "channel::text = ANY (ARRAY['sms'::character varying, 'email'::character varying, 'in_app'::character varying]::text[])", name: "communication_deliveries_channel_allowed"
    t.check_constraint "status::text = ANY (ARRAY['pending'::character varying, 'scheduled'::character varying, 'queued'::character varying, 'processing'::character varying, 'simulated'::character varying, 'suppressed'::character varying, 'cancelled'::character varying, 'sandbox_accepted'::character varying, 'accepted'::character varying, 'delivered'::character varying, 'failed'::character varying, 'undeliverable'::character varying, 'unknown'::character varying]::text[])", name: "communication_deliveries_status_allowed"
  end

  create_table "communication_delivery_receipts", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "communication_delivery_id", null: false
    t.string "event_type", null: false
    t.string "provider", null: false
    t.string "provider_event_id"
    t.string "provider_message_id"
    t.datetime "occurred_at", null: false
    t.jsonb "payload", default: {}, null: false
    t.string "verification_status", default: "unverified", null: false
    t.datetime "created_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.index ["communication_delivery_id"], name: "idx_on_communication_delivery_id_088f3aee03"
    t.index ["provider", "provider_event_id"], name: "index_communication_delivery_receipts_provider_event", unique: true, where: "(provider_event_id IS NOT NULL)"
  end

  create_table "communication_preferences", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "user_id"
    t.uuid "organisation_id", null: false
    t.uuid "school_id"
    t.string "destination"
    t.string "channel", null: false
    t.string "category", null: false
    t.boolean "opted_in", default: true, null: false
    t.datetime "changed_at", null: false
    t.string "change_source", default: "system", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["organisation_id", "school_id", "user_id", "destination", "channel", "category"], name: "index_communication_preferences_identity", unique: true
  end

  create_table "communication_suppressions", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "channel", null: false
    t.string "destination", null: false
    t.uuid "organisation_id"
    t.string "reason", null: false
    t.string "provider"
    t.string "provider_event_id"
    t.datetime "suppressed_at", null: false
    t.datetime "released_at"
    t.uuid "released_by_id"
    t.jsonb "metadata", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["channel", "destination", "organisation_id"], name: "index_communication_suppressions_lookup"
    t.index ["provider_event_id"], name: "index_communication_suppressions_on_provider_event_id", unique: true, where: "(provider_event_id IS NOT NULL)"
  end

  create_table "communication_templates", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "key", null: false
    t.integer "version", default: 1, null: false
    t.string "channel", null: false
    t.string "category", null: false
    t.string "protection", default: "platform", null: false
    t.string "locale", default: "en", null: false
    t.string "subject_template"
    t.text "body_template", null: false
    t.jsonb "variable_allowlist", default: [], null: false
    t.boolean "active", default: true, null: false
    t.uuid "organisation_id"
    t.uuid "school_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["key", "version", "channel", "locale"], name: "index_communication_templates_identity", unique: true
    t.check_constraint "category::text = ANY (ARRAY['platform_essential'::character varying, 'transactional_institutional'::character varying, 'commercial_optional'::character varying]::text[])", name: "communication_templates_category_allowed"
    t.check_constraint "protection::text = ANY (ARRAY['platform'::character varying, 'authentication'::character varying, 'institutional'::character varying, 'school_custom'::character varying, 'commercial'::character varying]::text[])", name: "communication_templates_protection_allowed"
  end

  create_table "communication_usage_records", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "organisation_id", null: false
    t.uuid "school_id"
    t.uuid "communication_delivery_id"
    t.string "source_solution", default: "core", null: false
    t.string "channel", null: false
    t.string "provider"
    t.string "category", null: false
    t.string "measurement_class", default: "estimated", null: false
    t.decimal "units", precision: 12, scale: 4, default: "1.0", null: false
    t.decimal "provider_cost", precision: 12, scale: 4
    t.string "currency"
    t.boolean "billing_eligible", default: false, null: false
    t.string "correlation_id"
    t.string "idempotency_key"
    t.datetime "recorded_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["communication_delivery_id"], name: "index_communication_usage_records_on_communication_delivery_id"
    t.index ["idempotency_key"], name: "index_communication_usage_records_on_idempotency_key", unique: true, where: "(idempotency_key IS NOT NULL)"
    t.index ["organisation_id"], name: "index_communication_usage_records_on_organisation_id"
    t.check_constraint "measurement_class::text = ANY (ARRAY['estimated'::character varying, 'measured'::character varying, 'provider_confirmed_usage'::character varying, 'provider_confirmed_cost'::character varying, 'unknown_cost'::character varying]::text[])", name: "communication_usage_measurement_class_allowed"
  end

  create_table "country_configurations", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "country_code", limit: 2, null: false
    t.string "display_name", null: false
    t.string "default_currency", limit: 3, null: false
    t.string "default_locale", default: "en", null: false
    t.string "default_timezone", default: "UTC", null: false
    t.string "phone_country_code", null: false
    t.jsonb "education_system_metadata", default: {}, null: false
    t.boolean "commercially_supported", default: false, null: false
    t.string "status", default: "active", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["country_code"], name: "index_country_configurations_on_country_code", unique: true
    t.check_constraint "country_code::text ~ '^[A-Z]{2}$'::text", name: "country_configurations_country_code_format"
    t.check_constraint "default_currency::text ~ '^[A-Z]{3}$'::text", name: "country_configurations_currency_format"
    t.check_constraint "status::text = ANY (ARRAY['active'::character varying::text, 'suspended'::character varying::text, 'archived'::character varying::text])", name: "country_configurations_status_allowed"
  end

  create_table "education_levels", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "organisation_id", null: false
    t.uuid "school_id", null: false
    t.string "country_code", limit: 2, null: false
    t.string "key", null: false
    t.string "name", null: false
    t.string "band", default: "other", null: false
    t.integer "position", default: 1, null: false
    t.string "status", default: "active", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["id", "school_id"], name: "index_education_levels_on_id_and_school_id", unique: true
    t.index ["organisation_id"], name: "index_education_levels_on_organisation_id"
    t.index ["school_id", "key"], name: "index_education_levels_on_school_id_and_key", unique: true
    t.index ["school_id"], name: "index_education_levels_on_school_id"
    t.check_constraint "band::text = ANY (ARRAY['early_childhood'::character varying, 'primary'::character varying, 'junior_secondary'::character varying, 'senior_secondary'::character varying, 'other'::character varying]::text[])", name: "education_levels_band_allowed"
    t.check_constraint "status::text = ANY (ARRAY['active'::character varying, 'archived'::character varying]::text[])", name: "education_levels_status_allowed"
  end

  create_table "enrolments", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "organisation_id", null: false
    t.uuid "school_id", null: false
    t.uuid "campus_id", null: false
    t.uuid "student_id", null: false
    t.uuid "academic_year_id", null: false
    t.string "status", default: "active", null: false
    t.date "enrolled_on", null: false
    t.date "ended_on"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["academic_year_id"], name: "index_enrolments_on_academic_year_id"
    t.index ["campus_id"], name: "index_enrolments_on_campus_id"
    t.index ["id", "organisation_id"], name: "index_enrolments_on_id_and_organisation_id", unique: true
    t.index ["id", "school_id"], name: "index_enrolments_on_id_and_school_id", unique: true
    t.index ["organisation_id"], name: "index_enrolments_on_organisation_id"
    t.index ["school_id", "status"], name: "index_enrolments_on_school_id_and_status"
    t.index ["school_id"], name: "index_enrolments_on_school_id"
    t.index ["student_id", "academic_year_id"], name: "index_enrolments_one_active_per_year", unique: true, where: "((status)::text = 'active'::text)"
    t.index ["student_id"], name: "index_enrolments_on_student_id"
    t.check_constraint "status::text = ANY (ARRAY['active'::character varying, 'completed'::character varying, 'transferred'::character varying, 'withdrawn'::character varying, 'archived'::character varying]::text[])", name: "enrolments_status_allowed"
  end

  create_table "event_processing_receipts", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "event_id", null: false
    t.string "consumer_key", null: false
    t.datetime "processed_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["event_id", "consumer_key"], name: "index_event_processing_receipts_unique", unique: true
  end

  create_table "finance_accounts", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "book_id", null: false
    t.uuid "parent_id"
    t.string "code", null: false
    t.string "name", null: false
    t.string "classification", null: false
    t.string "usage", default: "general", null: false
    t.boolean "posting", default: true, null: false
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["book_id", "code"], name: "index_finance_accounts_on_book_id_and_code", unique: true
    t.index ["book_id", "id"], name: "index_finance_accounts_on_book_id_and_id", unique: true
    t.index ["book_id"], name: "index_finance_accounts_on_book_id"
    t.check_constraint "(classification::text = ANY (ARRAY['asset'::character varying, 'liability'::character varying, 'equity'::character varying, 'income'::character varying, 'expense'::character varying]::text[])) AND (usage::text = ANY (ARRAY['general'::character varying, 'control'::character varying, 'clearing'::character varying]::text[])) AND id <> parent_id", name: "finance_account_kind"
  end

  create_table "finance_books", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "entity_id", null: false
    t.string "country", null: false
    t.string "currency", null: false
    t.integer "currency_precision", null: false
    t.string "configuration_version", null: false
    t.date "financial_year_start", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["entity_id"], name: "index_finance_books_on_entity_id", unique: true
    t.check_constraint "currency::text ~ '^[A-Z]{3}$'::text AND currency_precision >= 0 AND currency_precision <= 6", name: "finance_book_currency"
  end

  create_table "finance_entities", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "school_id", null: false
    t.string "legal_name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["school_id"], name: "index_finance_entities_on_school_id", unique: true
  end

  create_table "finance_grants", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "book_id", null: false
    t.uuid "membership_id", null: false
    t.uuid "campus_id"
    t.uuid "treasury_account_id"
    t.string "role", null: false
    t.jsonb "permissions", default: [], null: false
    t.bigint "approval_limit_minor"
    t.datetime "revoked_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["book_id"], name: "index_finance_grants_on_book_id"
    t.index ["campus_id"], name: "index_finance_grants_on_campus_id"
    t.index ["membership_id"], name: "index_finance_grants_on_membership_id"
    t.check_constraint "approval_limit_minor IS NULL OR approval_limit_minor > 0", name: "finance_grant_limit_positive"
  end

  create_table "finance_journals", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "book_id", null: false
    t.uuid "period_id", null: false
    t.uuid "request_id", null: false
    t.uuid "reversal_of_id"
    t.string "kind", null: false
    t.string "source_reference", null: false
    t.string "currency", null: false
    t.date "posting_on", null: false
    t.datetime "posted_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["book_id", "id"], name: "index_finance_journals_on_book_id_and_id", unique: true
    t.index ["book_id", "kind", "source_reference"], name: "idx_on_book_id_kind_source_reference_0f54124c50", unique: true
    t.index ["book_id"], name: "finance_one_opening_per_book", unique: true, where: "((kind)::text = 'opening'::text)"
    t.index ["book_id"], name: "index_finance_journals_on_book_id"
    t.index ["request_id"], name: "index_finance_journals_on_request_id", unique: true
    t.index ["reversal_of_id"], name: "index_finance_journals_on_reversal_of_id", unique: true
    t.check_constraint "(kind::text = ANY (ARRAY['manual'::character varying, 'opening'::character varying, 'reversal'::character varying]::text[])) AND (kind::text = 'reversal'::text) = (reversal_of_id IS NOT NULL)", name: "finance_journal_kind"
  end

  create_table "finance_lines", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "book_id", null: false
    t.uuid "journal_id", null: false
    t.uuid "account_id", null: false
    t.string "side", null: false
    t.bigint "amount_minor", null: false
    t.index ["account_id"], name: "index_finance_lines_on_account_id"
    t.index ["book_id"], name: "index_finance_lines_on_book_id"
    t.index ["journal_id"], name: "index_finance_lines_on_journal_id"
    t.check_constraint "amount_minor > 0 AND (side::text = ANY (ARRAY['debit'::character varying, 'credit'::character varying]::text[]))", name: "finance_line_amount"
  end

  create_table "finance_periods", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "book_id", null: false
    t.date "starts_on", null: false
    t.date "ends_on", null: false
    t.boolean "closed", default: false, null: false
    t.uuid "latest_decision_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["book_id", "id"], name: "index_finance_periods_on_book_id_and_id", unique: true
    t.index ["book_id"], name: "index_finance_periods_on_book_id"
    t.check_constraint "ends_on >= starts_on AND (NOT closed OR latest_decision_id IS NOT NULL)", name: "finance_period_bounds"
    t.exclusion_constraint "book_id WITH =, daterange(starts_on, ends_on, '[]'::text) WITH &&", using: :gist, name: "finance_period_no_overlap"
  end

  create_table "finance_requests", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "book_id", null: false
    t.uuid "maker_id", null: false
    t.uuid "reviewer_id"
    t.uuid "evidence_id"
    t.uuid "assignee_id"
    t.string "kind", null: false
    t.string "status", default: "draft", null: false
    t.string "reason", limit: 500, null: false
    t.jsonb "payload", default: {}, null: false
    t.integer "version", default: 1, null: false
    t.string "reviewed_digest"
    t.string "review_note", limit: 500
    t.datetime "reviewed_at"
    t.datetime "executed_at"
    t.date "due_on"
    t.string "priority", default: "normal", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["assignee_id"], name: "index_finance_requests_on_assignee_id"
    t.index ["book_id", "id"], name: "index_finance_requests_on_book_id_and_id", unique: true
    t.index ["book_id"], name: "index_finance_requests_on_book_id"
    t.index ["evidence_id"], name: "index_finance_requests_on_evidence_id"
    t.index ["maker_id"], name: "index_finance_requests_on_maker_id"
    t.index ["reviewer_id"], name: "index_finance_requests_on_reviewer_id"
    t.check_constraint "maker_id IS DISTINCT FROM reviewer_id AND version >= 1 AND (status::text = ANY (ARRAY['draft'::character varying, 'submitted'::character varying, 'under_review'::character varying, 'changes_requested'::character varying, 'approved'::character varying, 'rejected'::character varying, 'withdrawn'::character varying, 'expired'::character varying, 'executed'::character varying]::text[])) AND ((status::text <> ALL (ARRAY['approved'::character varying, 'executed'::character varying]::text[])) OR reviewer_id IS NOT NULL AND reviewed_digest IS NOT NULL AND reviewed_at IS NOT NULL)", name: "finance_request_lifecycle"
  end

  create_table "finance_treasury_accounts", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "book_id", null: false
    t.uuid "campus_id"
    t.uuid "account_id", null: false
    t.string "name", null: false
    t.string "kind", null: false
    t.string "institution"
    t.string "identifier_suffix", limit: 4
    t.boolean "restricted", default: false, null: false
    t.string "status", default: "unverified", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_finance_treasury_accounts_on_account_id", unique: true
    t.index ["book_id", "id"], name: "index_finance_treasury_accounts_on_book_id_and_id", unique: true
    t.index ["book_id"], name: "index_finance_treasury_accounts_on_book_id"
    t.index ["campus_id"], name: "index_finance_treasury_accounts_on_campus_id"
    t.check_constraint "(identifier_suffix IS NULL OR identifier_suffix::text ~ '^[0-9]{4}$'::text) AND (kind::text = ANY (ARRAY['bank'::character varying, 'mobile_money'::character varying, 'cash_office'::character varying, 'petty_cash'::character varying, 'provider_clearing'::character varying, 'other'::character varying]::text[])) AND (status::text = ANY (ARRAY['unverified'::character varying, 'archived'::character varying]::text[]))", name: "finance_treasury_kind"
  end

  create_table "guardian_relationships", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "organisation_id", null: false
    t.uuid "school_id", null: false
    t.uuid "guardian_id", null: false
    t.uuid "student_id", null: false
    t.string "relationship_type", default: "parent", null: false
    t.boolean "legal_guardian", default: false, null: false
    t.boolean "emergency_contact", default: false, null: false
    t.boolean "financial_responsibility", default: false, null: false
    t.boolean "portal_access_authorized", default: false, null: false
    t.string "status", default: "active", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["guardian_id", "student_id"], name: "index_guardian_relationships_on_guardian_id_and_student_id", unique: true
    t.index ["guardian_id"], name: "index_guardian_relationships_on_guardian_id"
    t.index ["organisation_id"], name: "index_guardian_relationships_on_organisation_id"
    t.index ["school_id"], name: "index_guardian_relationships_on_school_id"
    t.index ["student_id"], name: "index_guardian_relationships_on_student_id"
    t.check_constraint "relationship_type::text = ANY (ARRAY['parent'::character varying, 'guardian'::character varying, 'emergency_contact'::character varying, 'other'::character varying]::text[])", name: "guardian_relationships_type_allowed"
    t.check_constraint "status::text = ANY (ARRAY['active'::character varying, 'archived'::character varying]::text[])", name: "guardian_relationships_status_allowed"
  end

  create_table "guardians", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "organisation_id", null: false
    t.uuid "school_id", null: false
    t.uuid "user_id"
    t.string "display_name", null: false
    t.string "given_name"
    t.string "family_name"
    t.string "contact_phone_e164"
    t.string "contact_email"
    t.string "status", default: "active", null: false
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["id", "school_id"], name: "index_guardians_on_id_and_school_id", unique: true
    t.index ["organisation_id"], name: "index_guardians_on_organisation_id"
    t.index ["school_id", "contact_phone_e164"], name: "index_guardians_on_school_phone", where: "(contact_phone_e164 IS NOT NULL)"
    t.index ["school_id", "status"], name: "index_guardians_on_school_id_and_status"
    t.index ["school_id"], name: "index_guardians_on_school_id"
    t.index ["user_id"], name: "index_guardians_on_user_id"
    t.check_constraint "status::text = ANY (ARRAY['active'::character varying, 'archived'::character varying]::text[])", name: "guardians_status_allowed"
  end

  create_table "import_reviews", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "actor_id", null: false
    t.uuid "membership_id", null: false
    t.uuid "organisation_id", null: false
    t.uuid "school_id", null: false
    t.uuid "background_task_id"
    t.string "import_type", null: false
    t.string "file_digest", null: false
    t.string "status", default: "staged", null: false
    t.integer "revision", default: 0, null: false
    t.jsonb "mapping", default: {}, null: false
    t.jsonb "row_summary", default: {}, null: false
    t.jsonb "error_messages", default: [], null: false
    t.jsonb "sample_rows", default: [], null: false
    t.jsonb "unsupported_columns", default: [], null: false
    t.datetime "expires_at", null: false
    t.datetime "confirmed_at"
    t.datetime "completed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["actor_id"], name: "index_import_reviews_on_actor_id"
    t.index ["background_task_id"], name: "index_import_reviews_on_background_task_id"
    t.index ["expires_at"], name: "index_import_reviews_on_expires_at"
    t.index ["membership_id"], name: "index_import_reviews_on_membership_id"
    t.index ["organisation_id"], name: "index_import_reviews_on_organisation_id"
    t.index ["school_id"], name: "index_import_reviews_on_school_id"
    t.index ["status"], name: "index_import_reviews_on_status"
    t.check_constraint "import_type::text = ANY (ARRAY['students'::character varying, 'staff'::character varying]::text[])", name: "import_reviews_import_type_allowed"
    t.check_constraint "status::text = ANY (ARRAY['staged'::character varying, 'confirmed'::character varying, 'processing'::character varying, 'completed'::character varying, 'failed'::character varying, 'expired'::character varying, 'cancelled'::character varying]::text[])", name: "import_reviews_status_allowed"
  end

  create_table "institutional_files", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "organisation_id", null: false
    t.uuid "school_id"
    t.uuid "uploaded_by_id"
    t.string "purpose", default: "general", null: false
    t.string "original_filename", null: false
    t.string "content_type", null: false
    t.bigint "byte_size", default: 0, null: false
    t.string "status", default: "available", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["organisation_id"], name: "index_institutional_files_on_organisation_id"
    t.index ["school_id"], name: "index_institutional_files_on_school_id"
    t.check_constraint "status::text = ANY (ARRAY['available'::character varying::text, 'quarantined'::character varying::text, 'deleted'::character varying::text])", name: "institutional_files_status_allowed"
  end

  create_table "invitations", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "organisation_id", null: false
    t.uuid "school_id"
    t.uuid "campus_id"
    t.uuid "invited_by_id", null: false
    t.string "destination_e164", null: false
    t.string "role_key", null: false
    t.string "token_digest", null: false
    t.string "status", default: "pending", null: false
    t.string "scope_type", null: false
    t.datetime "expires_at", null: false
    t.datetime "accepted_at"
    t.datetime "revoked_at"
    t.uuid "accepted_by_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.uuid "target_staff_member_id"
    t.index ["accepted_by_id"], name: "index_invitations_on_accepted_by_id"
    t.index ["campus_id"], name: "index_invitations_on_campus_id"
    t.index ["destination_e164", "status"], name: "index_invitations_destination_status"
    t.index ["invited_by_id"], name: "index_invitations_on_invited_by_id"
    t.index ["organisation_id"], name: "index_invitations_on_organisation_id"
    t.index ["school_id"], name: "index_invitations_on_school_id"
    t.index ["status"], name: "index_invitations_on_status"
    t.index ["target_staff_member_id"], name: "index_invitations_on_target_staff_member_id"
    t.index ["token_digest"], name: "index_invitations_on_token_digest_unique", unique: true
    t.check_constraint "accepted_at IS NULL OR status::text = 'accepted'::text", name: "invitations_accepted_status_shape"
    t.check_constraint "destination_e164::text ~ '^[+][1-9][0-9]{7,14}$'::text", name: "invitations_destination_e164_format"
    t.check_constraint "revoked_at IS NULL OR status::text = 'revoked'::text", name: "invitations_revoked_status_shape"
    t.check_constraint "role_key::text = ANY (ARRAY['organisation_owner'::character varying, 'school_owner'::character varying, 'school_administrator'::character varying, 'bursar'::character varying, 'teacher'::character varying, 'admissions_officer'::character varying, 'librarian'::character varying, 'general_staff'::character varying, 'parent_guardian'::character varying, 'student'::character varying, 'independent_learner'::character varying]::text[])", name: "invitations_role_key_allowed"
    t.check_constraint "scope_type::text = 'organisation'::text AND school_id IS NULL AND campus_id IS NULL OR scope_type::text = 'school'::text AND school_id IS NOT NULL AND campus_id IS NULL OR scope_type::text = 'campus'::text AND school_id IS NOT NULL AND campus_id IS NOT NULL", name: "invitations_scope_shape"
    t.check_constraint "scope_type::text = ANY (ARRAY['organisation'::character varying, 'school'::character varying, 'campus'::character varying]::text[])", name: "invitations_scope_type_allowed"
    t.check_constraint "status::text = ANY (ARRAY['pending'::character varying, 'accepted'::character varying, 'expired'::character varying, 'revoked'::character varying]::text[])", name: "invitations_status_allowed"
  end

  create_table "marketing_enquiries", force: :cascade do |t|
    t.string "kind", default: "early_access", null: false
    t.string "full_name", null: false
    t.string "organisation_name", null: false
    t.string "country", null: false
    t.string "contact", null: false
    t.string "solution_interest"
    t.string "source_path"
    t.string "user_agent"
    t.string "ip_digest"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "product_interest"
    t.index ["created_at"], name: "index_marketing_enquiries_on_created_at"
    t.index ["kind"], name: "index_marketing_enquiries_on_kind"
  end

  create_table "memberships", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "user_id", null: false
    t.uuid "organisation_id", null: false
    t.uuid "school_id"
    t.uuid "campus_id"
    t.string "scope_type", null: false
    t.string "status", default: "active", null: false
    t.datetime "invited_at"
    t.datetime "activated_at"
    t.datetime "suspended_at"
    t.datetime "revoked_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "demo_key"
    t.index ["campus_id"], name: "index_memberships_on_campus_id"
    t.index ["demo_key"], name: "index_memberships_on_demo_key", unique: true, where: "(demo_key IS NOT NULL)"
    t.index ["organisation_id"], name: "index_memberships_on_organisation_id"
    t.index ["school_id"], name: "index_memberships_on_school_id"
    t.index ["status"], name: "index_memberships_on_status"
    t.index ["user_id", "campus_id"], name: "index_memberships_unique_campus_scope", unique: true, where: "((scope_type)::text = 'campus'::text)"
    t.index ["user_id", "organisation_id"], name: "index_memberships_unique_organisation_scope", unique: true, where: "((scope_type)::text = 'organisation'::text)"
    t.index ["user_id", "school_id"], name: "index_memberships_unique_school_scope", unique: true, where: "((scope_type)::text = 'school'::text)"
    t.index ["user_id"], name: "index_memberships_on_user_id"
    t.check_constraint "scope_type::text = 'organisation'::text AND school_id IS NULL AND campus_id IS NULL OR scope_type::text = 'school'::text AND school_id IS NOT NULL AND campus_id IS NULL OR scope_type::text = 'campus'::text AND school_id IS NOT NULL AND campus_id IS NOT NULL", name: "memberships_scope_shape"
    t.check_constraint "scope_type::text = ANY (ARRAY['organisation'::character varying::text, 'school'::character varying::text, 'campus'::character varying::text])", name: "memberships_scope_type_allowed"
    t.check_constraint "status::text = ANY (ARRAY['active'::character varying::text, 'invited'::character varying::text, 'suspended'::character varying::text, 'revoked'::character varying::text])", name: "memberships_status_allowed"
  end

  create_table "notifications", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "recipient_id", null: false
    t.uuid "organisation_id"
    t.uuid "school_id"
    t.string "category", null: false
    t.string "title", null: false
    t.text "body", null: false
    t.string "resource_type"
    t.uuid "resource_id"
    t.string "dedupe_key"
    t.datetime "read_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["dedupe_key"], name: "index_notifications_on_dedupe_key", unique: true, where: "(dedupe_key IS NOT NULL)"
    t.index ["organisation_id"], name: "index_notifications_on_organisation_id"
    t.index ["recipient_id", "created_at"], name: "index_notifications_on_recipient_id_and_created_at"
    t.index ["school_id"], name: "index_notifications_on_school_id"
  end

  create_table "onboarding_drafts", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "user_id", null: false
    t.string "current_step", null: false
    t.jsonb "payload", default: {}, null: false
    t.datetime "completed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_onboarding_drafts_on_user_id", unique: true
    t.check_constraint "char_length(btrim(current_step::text)) > 0", name: "onboarding_drafts_current_step_present"
  end

  create_table "organisations", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "display_name", null: false
    t.string "legal_name"
    t.string "status", default: "active", null: false
    t.string "country_code", limit: 2, null: false
    t.string "default_timezone", default: "UTC", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "demo_key"
    t.string "contact_email"
    t.string "contact_phone_e164"
    t.jsonb "preferences", default: {}, null: false
    t.string "governance_mode", default: "independent_school", null: false
    t.index ["country_code"], name: "index_organisations_on_country_code"
    t.index ["demo_key"], name: "index_organisations_on_demo_key", unique: true, where: "(demo_key IS NOT NULL)"
    t.index ["status"], name: "index_organisations_on_status"
    t.check_constraint "char_length(btrim(display_name::text)) > 0", name: "organisations_display_name_present"
    t.check_constraint "governance_mode::text = ANY (ARRAY['independent_school'::character varying::text, 'educational_organisation'::character varying::text])", name: "organisations_governance_mode_allowed"
    t.check_constraint "status::text = ANY (ARRAY['active'::character varying::text, 'suspended'::character varying::text, 'archived'::character varying::text])", name: "organisations_status_allowed"
  end

  create_table "otp_challenges", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "purpose", null: false
    t.string "destination_e164", null: false
    t.string "country_code", null: false
    t.string "code_digest", null: false
    t.uuid "user_id"
    t.integer "attempt_count", default: 0, null: false
    t.integer "max_attempts", default: 5, null: false
    t.datetime "expires_at", null: false
    t.datetime "consumed_at"
    t.datetime "last_sent_at", null: false
    t.string "request_ip"
    t.string "user_agent_digest"
    t.string "status", default: "pending", null: false
    t.string "correlation_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["correlation_id"], name: "index_otp_challenges_on_correlation_id"
    t.index ["destination_e164", "purpose", "status"], name: "index_otp_challenges_destination_purpose_status"
    t.index ["expires_at"], name: "index_otp_challenges_on_expires_at"
    t.index ["user_id"], name: "index_otp_challenges_on_user_id"
    t.check_constraint "attempt_count >= 0 AND max_attempts > 0", name: "otp_challenges_attempt_bounds"
    t.check_constraint "char_length(btrim(country_code::text)) = 2", name: "otp_challenges_country_code_iso2"
    t.check_constraint "consumed_at IS NULL OR status::text = 'consumed'::text", name: "otp_challenges_consumed_status_shape"
    t.check_constraint "destination_e164::text ~ '^[+][1-9][0-9]{7,14}$'::text", name: "otp_challenges_destination_e164_format"
    t.check_constraint "purpose::text = ANY (ARRAY['registration'::character varying, 'sign_in'::character varying, 'invitation_accept'::character varying, 'step_up'::character varying]::text[])", name: "otp_challenges_purpose_allowed"
    t.check_constraint "status::text = ANY (ARRAY['pending'::character varying, 'consumed'::character varying, 'expired'::character varying, 'locked'::character varying]::text[])", name: "otp_challenges_status_allowed"
  end

  create_table "outbox_events", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "event_id", null: false
    t.string "event_type", null: false
    t.integer "schema_version", default: 1, null: false
    t.uuid "organisation_id"
    t.uuid "school_id"
    t.uuid "campus_id"
    t.uuid "actor_id"
    t.string "resource_type"
    t.uuid "resource_id"
    t.string "correlation_id"
    t.jsonb "payload", default: {}, null: false
    t.bigint "stream_seq"
    t.string "delivery_status", default: "pending", null: false
    t.integer "attempt_count", default: 0, null: false
    t.datetime "available_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.datetime "claimed_at"
    t.string "claimed_by"
    t.datetime "delivered_at"
    t.datetime "failed_at"
    t.text "last_error"
    t.datetime "occurred_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["correlation_id"], name: "index_outbox_events_on_correlation_id"
    t.index ["delivery_status", "available_at"], name: "index_outbox_events_claimable"
    t.index ["event_id"], name: "index_outbox_events_on_event_id", unique: true
    t.index ["organisation_id"], name: "index_outbox_events_on_organisation_id"
    t.index ["school_id", "stream_seq"], name: "index_outbox_events_school_stream_seq", unique: true, where: "((school_id IS NOT NULL) AND (stream_seq IS NOT NULL))"
    t.check_constraint "delivery_status::text = ANY (ARRAY['pending'::character varying::text, 'claimed'::character varying::text, 'delivered'::character varying::text, 'failed'::character varying::text, 'dead'::character varying::text])", name: "outbox_events_delivery_status_allowed"
  end

  create_table "permission_overrides", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "membership_id", null: false
    t.string "permission_key", null: false
    t.string "effect", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["membership_id", "permission_key"], name: "index_permission_overrides_unique", unique: true
    t.index ["membership_id"], name: "index_permission_overrides_on_membership_id"
    t.check_constraint "effect::text = ANY (ARRAY['grant'::character varying::text, 'revoke'::character varying::text])", name: "permission_overrides_effect_allowed"
  end

  create_table "role_assignments", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "membership_id", null: false
    t.string "role_key", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["membership_id", "role_key"], name: "index_role_assignments_unique", unique: true
    t.index ["membership_id"], name: "index_role_assignments_on_membership_id"
    t.check_constraint "role_key::text = ANY (ARRAY['organisation_owner'::character varying::text, 'school_owner'::character varying::text, 'school_administrator'::character varying::text, 'bursar'::character varying::text, 'teacher'::character varying::text, 'admissions_officer'::character varying::text, 'librarian'::character varying::text, 'general_staff'::character varying::text, 'parent_guardian'::character varying::text, 'student'::character varying::text, 'independent_learner'::character varying::text])", name: "role_assignments_role_key_allowed"
  end

  create_table "scheduling_routine_assignments", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "routine_id", null: false
    t.uuid "organisation_id", null: false
    t.uuid "school_id", null: false
    t.uuid "campus_id"
    t.uuid "education_level_id"
    t.uuid "class_section_id"
    t.string "shift_key"
    t.jsonb "weekdays", default: [], null: false
    t.date "effective_from"
    t.date "effective_to"
    t.integer "priority", default: 100, null: false
    t.string "status", default: "active", null: false
    t.jsonb "metadata", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["routine_id"], name: "index_scheduling_routine_assignments_on_routine_id"
    t.index ["school_id", "status"], name: "index_scheduling_routine_assignments_on_school_id_and_status"
    t.check_constraint "status::text = ANY (ARRAY['active'::character varying, 'archived'::character varying]::text[])", name: "scheduling_routine_assignments_status"
  end

  create_table "scheduling_routine_intervals", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "routine_id", null: false
    t.string "classification", null: false
    t.string "label", null: false
    t.string "starts_at_local"
    t.string "ends_at_local"
    t.integer "duration_minutes"
    t.string "placement_rule", default: "fixed", null: false
    t.jsonb "placement_payload", default: {}, null: false
    t.integer "period_unit"
    t.jsonb "merged_block", default: {}, null: false
    t.integer "position", default: 0, null: false
    t.string "provenance", default: "confirmed", null: false
    t.jsonb "metadata", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["routine_id", "position"], name: "index_scheduling_routine_intervals_on_routine_id_and_position"
    t.check_constraint "classification::text = ANY (ARRAY['ordinary_teaching'::character varying, 'flexible_teaching'::character varying, 'protected_non_teaching'::character varying, 'break'::character varying, 'meal'::character varying, 'assembly'::character varying, 'registration'::character varying, 'transition'::character varying, 'arrival'::character varying, 'dismissal'::character varying, 'independent_study'::character varying, 'custom'::character varying, 'unallocated'::character varying, 'unknown'::character varying]::text[])", name: "scheduling_routine_intervals_classification"
    t.check_constraint "placement_rule::text = ANY (ARRAY['fixed'::character varying, 'relative_after_period'::character varying, 'flexible_window'::character varying, 'unknown'::character varying]::text[])", name: "scheduling_routine_intervals_placement"
    t.check_constraint "provenance::text = ANY (ARRAY['confirmed'::character varying, 'derived'::character varying, 'suggested'::character varying, 'reused'::character varying, 'unknown'::character varying]::text[])", name: "scheduling_routine_intervals_provenance"
  end

  create_table "scheduling_routines", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "organisation_id", null: false
    t.uuid "school_id", null: false
    t.string "name", null: false
    t.string "status", default: "draft", null: false
    t.string "approach", default: "structured", null: false
    t.string "timezone", null: false
    t.string "opens_at_local"
    t.string "closes_at_local"
    t.string "teaching_starts_at_local"
    t.string "teaching_ends_at_local"
    t.string "arrival_starts_at_local"
    t.string "arrival_ends_at_local"
    t.string "dismissal_starts_at_local"
    t.string "dismissal_ends_at_local"
    t.integer "ordinary_lesson_minutes"
    t.integer "transition_minutes", default: 0, null: false
    t.integer "lock_version", default: 0, null: false
    t.uuid "confirmed_by_id"
    t.datetime "confirmed_at"
    t.uuid "superseded_by_id"
    t.jsonb "metadata", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["school_id", "name"], name: "index_scheduling_routines_on_school_id_and_name"
    t.index ["school_id", "status"], name: "index_scheduling_routines_on_school_id_and_status"
    t.check_constraint "approach::text = ANY (ARRAY['structured'::character varying, 'flexible'::character varying, 'mixed_segment'::character varying]::text[])", name: "scheduling_routines_approach"
    t.check_constraint "status::text = ANY (ARRAY['draft'::character varying, 'ready'::character varying, 'active'::character varying, 'superseded'::character varying, 'archived'::character varying]::text[])", name: "scheduling_routines_status"
  end

  create_table "scheduling_setup_sessions", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "organisation_id", null: false
    t.uuid "school_id", null: false
    t.uuid "actor_id", null: false
    t.string "status", default: "in_progress", null: false
    t.string "current_question", default: "q.approach", null: false
    t.jsonb "answers", default: {}, null: false
    t.jsonb "metadata", default: {}, null: false
    t.uuid "active_routine_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["school_id", "actor_id", "status"], name: "idx_on_school_id_actor_id_status_d77839aa0d"
    t.check_constraint "status::text = ANY (ARRAY['in_progress'::character varying, 'completed'::character varying, 'abandoned'::character varying]::text[])", name: "scheduling_setup_sessions_status"
  end

  create_table "schools", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "organisation_id", null: false
    t.string "display_name", null: false
    t.string "status", default: "active", null: false
    t.string "school_classification", default: "other", null: false
    t.string "country_code", limit: 2, null: false
    t.string "timezone", default: "UTC", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "demo_key"
    t.string "contact_email"
    t.string "contact_phone_e164"
    t.string "contact_address"
    t.jsonb "branding_preferences", default: {}, null: false
    t.jsonb "solution_interests", default: [], null: false
    t.uuid "logo_institutional_file_id"
    t.index ["demo_key"], name: "index_schools_on_demo_key", unique: true, where: "(demo_key IS NOT NULL)"
    t.index ["logo_institutional_file_id"], name: "index_schools_on_logo_institutional_file_id"
    t.index ["organisation_id", "id"], name: "index_schools_on_organisation_id_and_id", unique: true
    t.index ["organisation_id"], name: "index_schools_on_organisation_id"
    t.index ["status"], name: "index_schools_on_status"
    t.check_constraint "char_length(btrim(display_name::text)) > 0", name: "schools_display_name_present"
    t.check_constraint "school_classification::text = ANY (ARRAY['early_childhood'::character varying::text, 'primary'::character varying::text, 'secondary'::character varying::text, 'mixed'::character varying::text, 'other'::character varying::text])", name: "schools_classification_allowed"
    t.check_constraint "status::text = ANY (ARRAY['active'::character varying::text, 'suspended'::character varying::text, 'archived'::character varying::text])", name: "schools_status_allowed"
  end

  create_table "solid_cable_messages", force: :cascade do |t|
    t.binary "channel", null: false
    t.binary "payload", null: false
    t.datetime "created_at", null: false
    t.bigint "channel_hash", null: false
    t.index ["channel_hash"], name: "index_solid_cable_messages_on_channel_hash"
    t.index ["created_at"], name: "index_solid_cable_messages_on_created_at"
  end

  create_table "solid_cache_entries", force: :cascade do |t|
    t.binary "key", null: false
    t.binary "value", null: false
    t.datetime "created_at", null: false
    t.bigint "key_hash", null: false
    t.integer "byte_size", null: false
    t.index ["byte_size"], name: "index_solid_cache_entries_on_byte_size"
    t.index ["key_hash", "byte_size"], name: "index_solid_cache_entries_on_key_hash_and_byte_size"
    t.index ["key_hash"], name: "index_solid_cache_entries_on_key_hash", unique: true
  end

  create_table "solid_queue_batch_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.bigint "batch_id", null: false
    t.datetime "created_at", null: false
    t.index ["batch_id"], name: "index_solid_queue_batch_executions_on_batch_id"
    t.index ["job_id"], name: "index_solid_queue_batch_executions_on_job_id", unique: true
  end

  create_table "solid_queue_batches", force: :cascade do |t|
    t.string "active_job_batch_id"
    t.string "description"
    t.text "on_finish"
    t.text "on_success"
    t.text "on_failure"
    t.text "metadata"
    t.integer "total_jobs", default: 0, null: false
    t.integer "completed_jobs", default: 0, null: false
    t.integer "failed_jobs", default: 0, null: false
    t.datetime "enqueued_at"
    t.datetime "finished_at"
    t.datetime "failed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["active_job_batch_id"], name: "index_solid_queue_batches_on_active_job_batch_id", unique: true
    t.index ["finished_at"], name: "index_solid_queue_batches_on_finished_at"
  end

  create_table "solid_queue_blocked_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.string "queue_name", null: false
    t.integer "priority", default: 0, null: false
    t.string "concurrency_key", null: false
    t.datetime "expires_at", null: false
    t.datetime "created_at", null: false
    t.index ["concurrency_key", "priority", "job_id"], name: "index_solid_queue_blocked_executions_for_release"
    t.index ["expires_at", "concurrency_key"], name: "index_solid_queue_blocked_executions_for_maintenance"
    t.index ["job_id"], name: "index_solid_queue_blocked_executions_on_job_id", unique: true
  end

  create_table "solid_queue_claimed_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.bigint "process_id"
    t.datetime "created_at", null: false
    t.index ["job_id"], name: "index_solid_queue_claimed_executions_on_job_id", unique: true
    t.index ["process_id", "job_id"], name: "index_solid_queue_claimed_executions_on_process_id_and_job_id"
  end

  create_table "solid_queue_failed_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.text "error"
    t.datetime "created_at", null: false
    t.index ["job_id"], name: "index_solid_queue_failed_executions_on_job_id", unique: true
  end

  create_table "solid_queue_jobs", force: :cascade do |t|
    t.string "queue_name", null: false
    t.string "class_name", null: false
    t.text "arguments"
    t.integer "priority", default: 0, null: false
    t.string "active_job_id"
    t.datetime "scheduled_at"
    t.datetime "finished_at"
    t.string "concurrency_key"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "batch_id"
    t.index ["active_job_id"], name: "index_solid_queue_jobs_on_active_job_id"
    t.index ["batch_id"], name: "index_solid_queue_jobs_on_batch_id"
    t.index ["class_name"], name: "index_solid_queue_jobs_on_class_name"
    t.index ["finished_at"], name: "index_solid_queue_jobs_on_finished_at"
    t.index ["queue_name", "finished_at"], name: "index_solid_queue_jobs_for_filtering"
    t.index ["scheduled_at", "finished_at"], name: "index_solid_queue_jobs_for_alerting"
  end

  create_table "solid_queue_pauses", force: :cascade do |t|
    t.string "queue_name", null: false
    t.datetime "created_at", null: false
    t.index ["queue_name"], name: "index_solid_queue_pauses_on_queue_name", unique: true
  end

  create_table "solid_queue_processes", force: :cascade do |t|
    t.string "kind", null: false
    t.datetime "last_heartbeat_at", null: false
    t.bigint "supervisor_id"
    t.integer "pid", null: false
    t.string "hostname"
    t.text "metadata"
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.index ["last_heartbeat_at"], name: "index_solid_queue_processes_on_last_heartbeat_at"
    t.index ["name", "supervisor_id"], name: "index_solid_queue_processes_on_name_and_supervisor_id", unique: true
    t.index ["supervisor_id"], name: "index_solid_queue_processes_on_supervisor_id"
  end

  create_table "solid_queue_ready_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.string "queue_name", null: false
    t.integer "priority", default: 0, null: false
    t.datetime "created_at", null: false
    t.index ["job_id"], name: "index_solid_queue_ready_executions_on_job_id", unique: true
    t.index ["priority", "job_id"], name: "index_solid_queue_poll_all"
    t.index ["queue_name", "priority", "job_id"], name: "index_solid_queue_poll_by_queue"
  end

  create_table "solid_queue_recurring_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.string "task_key", null: false
    t.datetime "run_at", null: false
    t.datetime "created_at", null: false
    t.index ["job_id"], name: "index_solid_queue_recurring_executions_on_job_id", unique: true
    t.index ["task_key", "run_at"], name: "index_solid_queue_recurring_executions_on_task_key_and_run_at", unique: true
  end

  create_table "solid_queue_recurring_tasks", force: :cascade do |t|
    t.string "key", null: false
    t.string "schedule", null: false
    t.string "command", limit: 2048
    t.string "class_name"
    t.text "arguments"
    t.string "queue_name"
    t.integer "priority", default: 0
    t.boolean "static", default: true, null: false
    t.text "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["key"], name: "index_solid_queue_recurring_tasks_on_key", unique: true
    t.index ["static"], name: "index_solid_queue_recurring_tasks_on_static"
  end

  create_table "solid_queue_scheduled_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.string "queue_name", null: false
    t.integer "priority", default: 0, null: false
    t.datetime "scheduled_at", null: false
    t.datetime "created_at", null: false
    t.index ["job_id"], name: "index_solid_queue_scheduled_executions_on_job_id", unique: true
    t.index ["scheduled_at", "priority", "job_id"], name: "index_solid_queue_dispatch_all"
  end

  create_table "solid_queue_semaphores", force: :cascade do |t|
    t.string "key", null: false
    t.integer "value", default: 1, null: false
    t.datetime "expires_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["expires_at"], name: "index_solid_queue_semaphores_on_expires_at"
    t.index ["key", "value"], name: "index_solid_queue_semaphores_on_key_and_value"
    t.index ["key"], name: "index_solid_queue_semaphores_on_key", unique: true
  end

  create_table "solution_entitlements", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "organisation_id", null: false
    t.uuid "school_id"
    t.string "solution_key", null: false
    t.string "status", default: "active", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "demo_key"
    t.uuid "subscription_id"
    t.string "source", default: "manual"
    t.datetime "starts_at"
    t.datetime "ends_at"
    t.string "access_mode", default: "full"
    t.index ["demo_key"], name: "index_solution_entitlements_on_demo_key", unique: true, where: "(demo_key IS NOT NULL)"
    t.index ["organisation_id", "solution_key"], name: "index_solution_entitlements_unique_org_scope", unique: true, where: "(school_id IS NULL)"
    t.index ["school_id", "solution_key"], name: "index_solution_entitlements_unique_school_scope", unique: true, where: "(school_id IS NOT NULL)"
    t.index ["status"], name: "index_solution_entitlements_on_status"
    t.index ["subscription_id"], name: "index_solution_entitlements_on_subscription_id"
    t.check_constraint "solution_key::text = ANY (ARRAY['timetable'::character varying::text, 'finance'::character varying::text, 'academics'::character varying::text, 'connect'::character varying::text, 'admissions'::character varying::text, 'attendance'::character varying::text, 'teaching'::character varying::text, 'workforce'::character varying::text, 'library'::character varying::text, 'commerce'::character varying::text, 'learn'::character varying::text, 'intelligence'::character varying::text, 'commercial'::character varying::text])", name: "solution_entitlements_solution_key_allowed"
    t.check_constraint "status::text = ANY (ARRAY['active'::character varying::text, 'suspended'::character varying::text, 'expired'::character varying::text])", name: "solution_entitlements_status_allowed"
  end

  create_table "staff_members", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "organisation_id", null: false
    t.uuid "school_id", null: false
    t.uuid "campus_id"
    t.uuid "user_id"
    t.string "employee_code"
    t.string "display_name", null: false
    t.string "given_name"
    t.string "family_name"
    t.string "staff_category", default: "teacher", null: false
    t.string "employment_status", default: "active", null: false
    t.string "contact_email"
    t.string "contact_phone_e164"
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["campus_id"], name: "index_staff_members_on_campus_id"
    t.index ["id", "school_id"], name: "index_staff_members_on_id_and_school_id", unique: true
    t.index ["organisation_id"], name: "index_staff_members_on_organisation_id"
    t.index ["school_id", "employee_code"], name: "index_staff_members_on_school_employee_code", unique: true, where: "(employee_code IS NOT NULL)"
    t.index ["school_id", "staff_category", "employment_status"], name: "index_staff_members_on_school_category_status"
    t.index ["school_id"], name: "index_staff_members_on_school_id"
    t.index ["user_id"], name: "index_staff_members_on_user_id"
    t.check_constraint "employment_status::text = ANY (ARRAY['active'::character varying, 'inactive'::character varying, 'archived'::character varying]::text[])", name: "staff_members_status_allowed"
    t.check_constraint "staff_category::text = ANY (ARRAY['teacher'::character varying, 'administrator'::character varying, 'support'::character varying, 'other'::character varying]::text[])", name: "staff_members_category_allowed"
  end

  create_table "student_registration_drafts", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "organisation_id", null: false
    t.uuid "school_id", null: false
    t.uuid "actor_user_id", null: false
    t.string "current_step", default: "personal", null: false
    t.jsonb "payload", default: {}, null: false
    t.string "idempotency_key", null: false
    t.string "status", default: "draft", null: false
    t.uuid "completed_student_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.jsonb "completed_steps", default: [], null: false
    t.datetime "expires_at"
    t.integer "revision", default: 0, null: false
    t.index ["expires_at"], name: "index_student_reg_drafts_on_expires_at"
    t.index ["idempotency_key"], name: "index_student_registration_drafts_on_idempotency_key", unique: true
    t.index ["organisation_id"], name: "index_student_registration_drafts_on_organisation_id"
    t.index ["school_id", "actor_user_id", "status"], name: "index_student_reg_drafts_on_school_actor_status"
    t.index ["school_id"], name: "index_student_registration_drafts_on_school_id"
    t.check_constraint "status::text = ANY (ARRAY['draft'::character varying, 'completed'::character varying, 'abandoned'::character varying]::text[])", name: "student_registration_drafts_status_allowed"
  end

  create_table "students", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "organisation_id", null: false
    t.uuid "school_id", null: false
    t.uuid "primary_campus_id"
    t.uuid "user_id"
    t.string "student_identifier"
    t.string "given_name", null: false
    t.string "family_name", null: false
    t.string "other_names"
    t.date "date_of_birth"
    t.string "gender"
    t.string "status", default: "active", null: false
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["id", "organisation_id"], name: "index_students_on_id_and_organisation_id", unique: true
    t.index ["id", "school_id"], name: "index_students_on_id_and_school_id", unique: true
    t.index ["organisation_id"], name: "index_students_on_organisation_id"
    t.index ["school_id", "family_name", "given_name"], name: "index_students_on_school_id_and_family_name_and_given_name"
    t.index ["school_id", "status"], name: "index_students_on_school_id_and_status"
    t.index ["school_id", "student_identifier"], name: "index_students_on_school_identifier", unique: true, where: "(student_identifier IS NOT NULL)"
    t.index ["school_id"], name: "index_students_on_school_id"
    t.index ["user_id"], name: "index_students_on_user_id"
    t.check_constraint "status::text = ANY (ARRAY['active'::character varying, 'inactive'::character varying, 'alumni'::character varying, 'archived'::character varying]::text[])", name: "students_status_allowed"
  end

  create_table "subject_offerings", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "organisation_id", null: false
    t.uuid "school_id", null: false
    t.uuid "subject_id", null: false
    t.uuid "academic_year_id", null: false
    t.uuid "education_level_id"
    t.uuid "class_section_id"
    t.string "status", default: "active", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["academic_year_id"], name: "index_subject_offerings_on_academic_year_id"
    t.index ["class_section_id"], name: "index_subject_offerings_on_class_section_id"
    t.index ["education_level_id"], name: "index_subject_offerings_on_education_level_id"
    t.index ["organisation_id"], name: "index_subject_offerings_on_organisation_id"
    t.index ["school_id"], name: "index_subject_offerings_on_school_id"
    t.index ["subject_id"], name: "index_subject_offerings_on_subject_id"
    t.check_constraint "education_level_id IS NOT NULL OR class_section_id IS NOT NULL", name: "subject_offerings_scope_present"
    t.check_constraint "status::text = ANY (ARRAY['active'::character varying, 'archived'::character varying]::text[])", name: "subject_offerings_status_allowed"
  end

  create_table "subjects", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "organisation_id", null: false
    t.uuid "school_id", null: false
    t.string "code"
    t.string "name", null: false
    t.string "status", default: "active", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["id", "school_id"], name: "index_subjects_on_id_and_school_id", unique: true
    t.index ["organisation_id"], name: "index_subjects_on_organisation_id"
    t.index ["school_id", "name"], name: "index_subjects_on_school_id_and_name", unique: true
    t.index ["school_id"], name: "index_subjects_on_school_id"
    t.check_constraint "status::text = ANY (ARRAY['active'::character varying, 'archived'::character varying]::text[])", name: "subjects_status_allowed"
  end

  create_table "teaching_assignments", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "organisation_id", null: false
    t.uuid "school_id", null: false
    t.uuid "staff_member_id", null: false
    t.uuid "academic_year_id", null: false
    t.uuid "class_section_id"
    t.uuid "subject_id"
    t.string "assignment_role", default: "subject_teacher", null: false
    t.string "status", default: "active", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["academic_year_id"], name: "index_teaching_assignments_on_academic_year_id"
    t.index ["class_section_id"], name: "index_teaching_assignments_on_class_section_id"
    t.index ["class_section_id"], name: "index_teaching_assignments_one_active_class_teacher", unique: true, where: "(((assignment_role)::text = 'class_teacher'::text) AND ((status)::text = 'active'::text) AND (class_section_id IS NOT NULL))"
    t.index ["organisation_id"], name: "index_teaching_assignments_on_organisation_id"
    t.index ["school_id"], name: "index_teaching_assignments_on_school_id"
    t.index ["staff_member_id"], name: "index_teaching_assignments_on_staff_member_id"
    t.index ["subject_id"], name: "index_teaching_assignments_on_subject_id"
    t.check_constraint "assignment_role::text = ANY (ARRAY['class_teacher'::character varying, 'subject_teacher'::character varying, 'both'::character varying]::text[])", name: "teaching_assignments_role_allowed"
    t.check_constraint "class_section_id IS NOT NULL OR subject_id IS NOT NULL", name: "teaching_assignments_target_present"
    t.check_constraint "status::text = ANY (ARRAY['active'::character varying, 'archived'::character varying]::text[])", name: "teaching_assignments_status_allowed"
  end

  create_table "timetable_allocations", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "version_id", null: false
    t.uuid "time_slot_id"
    t.integer "day_of_week", null: false
    t.uuid "class_section_id", null: false
    t.uuid "subject_id", null: false
    t.uuid "staff_member_id"
    t.uuid "room_id"
    t.string "source", default: "manual", null: false
    t.jsonb "metadata", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "starts_at_local", null: false
    t.string "ends_at_local", null: false
    t.integer "duration_minutes", null: false
    t.index ["version_id", "day_of_week", "class_section_id", "starts_at_local"], name: "index_timetable_allocations_class_day_start"
    t.index ["version_id", "day_of_week", "time_slot_id", "class_section_id"], name: "index_timetable_allocations_class_slot", unique: true, where: "(time_slot_id IS NOT NULL)"
  end

  create_table "timetable_calendars", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "organisation_id", null: false
    t.uuid "school_id", null: false
    t.uuid "campus_id"
    t.uuid "academic_year_id", null: false
    t.uuid "academic_period_id"
    t.string "name", null: false
    t.string "status", default: "draft", null: false
    t.jsonb "teaching_days", default: [], null: false
    t.jsonb "metadata", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["school_id", "academic_year_id", "name"], name: "index_timetable_calendars_identity", unique: true
    t.check_constraint "status::text = ANY (ARRAY['draft'::character varying, 'active'::character varying, 'archived'::character varying]::text[])", name: "timetable_calendars_status"
  end

  create_table "timetable_conflicts", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "version_id", null: false
    t.string "code", null: false
    t.string "severity", null: false
    t.string "status", default: "open", null: false
    t.string "message", null: false
    t.jsonb "allocation_ids", default: [], null: false
    t.jsonb "metadata", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["version_id", "code", "status"], name: "index_timetable_conflicts_on_version_id_and_code_and_status"
    t.check_constraint "severity::text = ANY (ARRAY['hard'::character varying, 'soft'::character varying]::text[])", name: "timetable_conflicts_severity"
  end

  create_table "timetable_constraint_rules", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "organisation_id", null: false
    t.uuid "school_id", null: false
    t.uuid "calendar_id"
    t.string "code", null: false
    t.string "severity", null: false
    t.string "status", default: "active", null: false
    t.jsonb "parameters", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["school_id", "calendar_id", "code"], name: "index_timetable_constraint_rules_unique", unique: true
    t.check_constraint "severity::text = ANY (ARRAY['hard'::character varying, 'soft'::character varying]::text[])", name: "timetable_constraint_rules_severity"
  end

  create_table "timetable_generation_requests", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "calendar_id", null: false
    t.uuid "organisation_id", null: false
    t.uuid "school_id", null: false
    t.uuid "actor_id"
    t.string "status", default: "queued", null: false
    t.string "engine", default: "undecided", null: false
    t.jsonb "input_snapshot", default: {}, null: false
    t.jsonb "progress", default: {}, null: false
    t.jsonb "result_summary", default: {}, null: false
    t.text "failure_reason"
    t.datetime "started_at"
    t.datetime "finished_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["calendar_id"], name: "index_timetable_generation_requests_on_calendar_id"
    t.check_constraint "status::text = ANY (ARRAY['queued'::character varying, 'preparing'::character varying, 'processing'::character varying, 'finalizing'::character varying, 'completed'::character varying, 'failed'::character varying, 'cancelled'::character varying]::text[])", name: "timetable_generation_requests_status"
  end

  create_table "timetable_lesson_requirements", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "calendar_id", null: false
    t.uuid "class_section_id", null: false
    t.uuid "subject_id", null: false
    t.integer "lessons_per_week", null: false
    t.integer "lesson_duration_minutes"
    t.uuid "preferred_staff_member_id"
    t.jsonb "metadata", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["calendar_id", "class_section_id", "subject_id"], name: "index_timetable_lesson_requirements_unique", unique: true
  end

  create_table "timetable_rooms", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "organisation_id", null: false
    t.uuid "school_id", null: false
    t.uuid "campus_id"
    t.string "code", null: false
    t.string "name", null: false
    t.integer "capacity"
    t.string "status", default: "active", null: false
    t.jsonb "metadata", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["school_id", "code"], name: "index_timetable_rooms_on_school_id_and_code", unique: true
  end

  create_table "timetable_teacher_availabilities", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "calendar_id", null: false
    t.uuid "staff_member_id", null: false
    t.integer "day_of_week", null: false
    t.string "starts_at_local", null: false
    t.string "ends_at_local", null: false
    t.boolean "available", default: true, null: false
    t.jsonb "metadata", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["calendar_id", "staff_member_id", "day_of_week", "starts_at_local"], name: "index_timetable_teacher_availabilities_unique", unique: true
  end

  create_table "timetable_time_slots", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "calendar_id", null: false
    t.string "code", null: false
    t.string "label", null: false
    t.string "slot_kind", default: "teaching", null: false
    t.integer "position", default: 0, null: false
    t.string "starts_at_local", null: false
    t.string "ends_at_local", null: false
    t.integer "duration_minutes", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.jsonb "weekdays", default: [], null: false
    t.uuid "scheduling_routine_id"
    t.string "source", default: "manual", null: false
    t.index ["calendar_id", "code"], name: "index_timetable_time_slots_on_calendar_id_and_code", unique: true
    t.index ["scheduling_routine_id"], name: "index_timetable_time_slots_on_scheduling_routine_id"
    t.check_constraint "slot_kind::text = ANY (ARRAY['teaching'::character varying, 'break'::character varying, 'assembly'::character varying, 'other'::character varying]::text[])", name: "timetable_time_slots_kind"
    t.check_constraint "source::text = ANY (ARRAY['manual'::character varying, 'derived_from_routine'::character varying]::text[])", name: "timetable_time_slots_source"
  end

  create_table "timetable_versions", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "calendar_id", null: false
    t.uuid "organisation_id", null: false
    t.uuid "school_id", null: false
    t.integer "version_number", null: false
    t.string "status", default: "draft", null: false
    t.string "source", default: "manual", null: false
    t.uuid "generated_from_request_id"
    t.datetime "published_at"
    t.uuid "published_by_id"
    t.jsonb "input_snapshot", default: {}, null: false
    t.jsonb "quality_scores", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["calendar_id", "version_number"], name: "index_timetable_versions_on_calendar_id_and_version_number", unique: true
    t.check_constraint "status::text = ANY (ARRAY['draft'::character varying, 'validated'::character varying, 'published'::character varying, 'archived'::character varying, 'superseded'::character varying]::text[])", name: "timetable_versions_status"
  end

  create_table "users", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "display_name", null: false
    t.string "status", default: "active", null: false
    t.string "primary_email"
    t.string "primary_phone_e164"
    t.datetime "email_verified_at"
    t.datetime "phone_verified_at"
    t.boolean "platform_operator", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "demo_key"
    t.index ["demo_key"], name: "index_users_on_demo_key", unique: true, where: "(demo_key IS NOT NULL)"
    t.index ["primary_email"], name: "index_users_on_primary_email_unique", unique: true, where: "(primary_email IS NOT NULL)"
    t.index ["primary_phone_e164"], name: "index_users_on_primary_phone_unique", unique: true, where: "(primary_phone_e164 IS NOT NULL)"
    t.index ["status"], name: "index_users_on_status"
    t.check_constraint "char_length(btrim(display_name::text)) > 0", name: "users_display_name_present"
    t.check_constraint "email_verified_at IS NULL OR primary_email IS NOT NULL", name: "users_email_verified_requires_email"
    t.check_constraint "phone_verified_at IS NULL OR primary_phone_e164 IS NOT NULL", name: "users_phone_verified_requires_phone"
    t.check_constraint "primary_phone_e164 IS NULL OR primary_phone_e164::text ~ '^\\+[1-9][0-9]{7,14}$'::text", name: "users_phone_e164_format"
    t.check_constraint "status::text = ANY (ARRAY['active'::character varying::text, 'suspended'::character varying::text, 'archived'::character varying::text])", name: "users_status_allowed"
  end

  add_foreign_key "academic_periods", "academic_years"
  add_foreign_key "academic_periods", "academic_years", column: ["academic_year_id", "school_id"], primary_key: ["id", "school_id"], name: "fk_academic_periods_year_school_ancestry"
  add_foreign_key "academic_periods", "organisations"
  add_foreign_key "academic_periods", "schools"
  add_foreign_key "academic_years", "organisations"
  add_foreign_key "academic_years", "schools"
  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "audit_events", "organisations"
  add_foreign_key "audit_events", "schools"
  add_foreign_key "audit_events", "users", column: "actor_id"
  add_foreign_key "auth_sessions", "memberships"
  add_foreign_key "auth_sessions", "users"
  add_foreign_key "background_tasks", "organisations"
  add_foreign_key "background_tasks", "schools"
  add_foreign_key "background_tasks", "users", column: "actor_id"
  add_foreign_key "campuses", "organisations"
  add_foreign_key "campuses", "schools"
  add_foreign_key "campuses", "schools", column: ["school_id", "organisation_id"], primary_key: ["id", "organisation_id"], name: "fk_campuses_school_organisation_ancestry"
  add_foreign_key "class_placements", "class_sections"
  add_foreign_key "class_placements", "class_sections", column: ["class_section_id", "school_id"], primary_key: ["id", "school_id"], name: "fk_class_placements_class_school_ancestry"
  add_foreign_key "class_placements", "enrolments"
  add_foreign_key "class_placements", "enrolments", column: ["enrolment_id", "school_id"], primary_key: ["id", "school_id"], name: "fk_class_placements_enrolment_school_ancestry"
  add_foreign_key "class_placements", "organisations"
  add_foreign_key "class_placements", "schools"
  add_foreign_key "class_sections", "academic_years"
  add_foreign_key "class_sections", "academic_years", column: ["academic_year_id", "school_id"], primary_key: ["id", "school_id"], name: "fk_class_sections_year_school_ancestry"
  add_foreign_key "class_sections", "campuses"
  add_foreign_key "class_sections", "campuses", column: ["campus_id", "school_id"], primary_key: ["id", "school_id"], name: "fk_class_sections_campus_school_ancestry"
  add_foreign_key "class_sections", "education_levels"
  add_foreign_key "class_sections", "organisations"
  add_foreign_key "class_sections", "schools"
  add_foreign_key "class_sections", "schools", column: ["school_id", "organisation_id"], primary_key: ["id", "organisation_id"], name: "fk_class_sections_school_organisation_ancestry"
  add_foreign_key "class_sections", "staff_members", column: "class_teacher_staff_member_id", on_delete: :nullify
  add_foreign_key "commercial_invoices", "commercial_billing_accounts", column: "billing_account_id"
  add_foreign_key "commercial_payments", "commercial_invoices", column: "invoice_id"
  add_foreign_key "commercial_prices", "commercial_price_books", column: "price_book_id"
  add_foreign_key "commercial_quotes", "commercial_billing_accounts", column: "billing_account_id"
  add_foreign_key "commercial_quotes", "commercial_price_books", column: "price_book_id"
  add_foreign_key "commercial_subscription_items", "commercial_subscriptions", column: "subscription_id"
  add_foreign_key "commercial_subscriptions", "commercial_billing_accounts", column: "billing_account_id"
  add_foreign_key "communication_delivery_receipts", "communication_deliveries"
  add_foreign_key "education_levels", "organisations"
  add_foreign_key "education_levels", "schools"
  add_foreign_key "enrolments", "academic_years"
  add_foreign_key "enrolments", "academic_years", column: ["academic_year_id", "school_id"], primary_key: ["id", "school_id"], name: "fk_enrolments_year_school_ancestry"
  add_foreign_key "enrolments", "campuses"
  add_foreign_key "enrolments", "campuses", column: ["campus_id", "school_id"], primary_key: ["id", "school_id"], name: "fk_enrolments_campus_school_ancestry"
  add_foreign_key "enrolments", "organisations"
  add_foreign_key "enrolments", "schools"
  add_foreign_key "enrolments", "schools", column: ["school_id", "organisation_id"], primary_key: ["id", "organisation_id"], name: "fk_enrolments_school_organisation_ancestry"
  add_foreign_key "enrolments", "students"
  add_foreign_key "enrolments", "students", column: ["student_id", "school_id"], primary_key: ["id", "school_id"], name: "fk_enrolments_student_school_ancestry"
  add_foreign_key "finance_accounts", "finance_accounts", column: ["book_id", "parent_id"], primary_key: ["book_id", "id"]
  add_foreign_key "finance_accounts", "finance_books", column: "book_id"
  add_foreign_key "finance_books", "finance_entities", column: "entity_id"
  add_foreign_key "finance_entities", "schools"
  add_foreign_key "finance_grants", "campuses"
  add_foreign_key "finance_grants", "finance_books", column: "book_id"
  add_foreign_key "finance_grants", "finance_treasury_accounts", column: ["book_id", "treasury_account_id"], primary_key: ["book_id", "id"]
  add_foreign_key "finance_grants", "memberships"
  add_foreign_key "finance_journals", "finance_books", column: "book_id"
  add_foreign_key "finance_journals", "finance_journals", column: ["book_id", "reversal_of_id"], primary_key: ["book_id", "id"]
  add_foreign_key "finance_journals", "finance_periods", column: ["book_id", "period_id"], primary_key: ["book_id", "id"]
  add_foreign_key "finance_journals", "finance_requests", column: ["book_id", "request_id"], primary_key: ["book_id", "id"]
  add_foreign_key "finance_lines", "finance_accounts", column: ["book_id", "account_id"], primary_key: ["book_id", "id"]
  add_foreign_key "finance_lines", "finance_books", column: "book_id"
  add_foreign_key "finance_lines", "finance_journals", column: ["book_id", "journal_id"], primary_key: ["book_id", "id"]
  add_foreign_key "finance_periods", "finance_books", column: "book_id"
  add_foreign_key "finance_periods", "finance_requests", column: ["book_id", "latest_decision_id"], primary_key: ["book_id", "id"]
  add_foreign_key "finance_requests", "finance_books", column: "book_id"
  add_foreign_key "finance_requests", "institutional_files", column: "evidence_id"
  add_foreign_key "finance_requests", "memberships", column: "assignee_id"
  add_foreign_key "finance_requests", "users", column: "maker_id"
  add_foreign_key "finance_requests", "users", column: "reviewer_id"
  add_foreign_key "finance_treasury_accounts", "campuses"
  add_foreign_key "finance_treasury_accounts", "finance_accounts", column: ["book_id", "account_id"], primary_key: ["book_id", "id"]
  add_foreign_key "finance_treasury_accounts", "finance_books", column: "book_id"
  add_foreign_key "guardian_relationships", "guardians"
  add_foreign_key "guardian_relationships", "guardians", column: ["guardian_id", "school_id"], primary_key: ["id", "school_id"], name: "fk_guardian_relationships_guardian_school_ancestry"
  add_foreign_key "guardian_relationships", "organisations"
  add_foreign_key "guardian_relationships", "schools"
  add_foreign_key "guardian_relationships", "students"
  add_foreign_key "guardian_relationships", "students", column: ["student_id", "school_id"], primary_key: ["id", "school_id"], name: "fk_guardian_relationships_student_school_ancestry"
  add_foreign_key "guardians", "organisations"
  add_foreign_key "guardians", "schools"
  add_foreign_key "guardians", "users"
  add_foreign_key "import_reviews", "background_tasks"
  add_foreign_key "import_reviews", "memberships"
  add_foreign_key "import_reviews", "organisations"
  add_foreign_key "import_reviews", "schools"
  add_foreign_key "import_reviews", "users", column: "actor_id"
  add_foreign_key "institutional_files", "organisations"
  add_foreign_key "institutional_files", "schools"
  add_foreign_key "institutional_files", "users", column: "uploaded_by_id"
  add_foreign_key "invitations", "campuses"
  add_foreign_key "invitations", "campuses", column: ["campus_id", "school_id"], primary_key: ["id", "school_id"], name: "fk_invitations_campus_school_ancestry"
  add_foreign_key "invitations", "organisations"
  add_foreign_key "invitations", "schools"
  add_foreign_key "invitations", "schools", column: ["school_id", "organisation_id"], primary_key: ["id", "organisation_id"], name: "fk_invitations_school_organisation_ancestry"
  add_foreign_key "invitations", "staff_members", column: "target_staff_member_id", on_delete: :nullify
  add_foreign_key "invitations", "users", column: "accepted_by_id"
  add_foreign_key "invitations", "users", column: "invited_by_id"
  add_foreign_key "memberships", "campuses"
  add_foreign_key "memberships", "campuses", column: ["campus_id", "school_id"], primary_key: ["id", "school_id"], name: "fk_memberships_campus_school_ancestry"
  add_foreign_key "memberships", "organisations"
  add_foreign_key "memberships", "schools"
  add_foreign_key "memberships", "schools", column: ["school_id", "organisation_id"], primary_key: ["id", "organisation_id"], name: "fk_memberships_school_organisation_ancestry"
  add_foreign_key "memberships", "users"
  add_foreign_key "notifications", "organisations"
  add_foreign_key "notifications", "schools"
  add_foreign_key "notifications", "users", column: "recipient_id"
  add_foreign_key "onboarding_drafts", "users"
  add_foreign_key "organisations", "country_configurations", column: "country_code", primary_key: "country_code"
  add_foreign_key "otp_challenges", "users"
  add_foreign_key "outbox_events", "campuses"
  add_foreign_key "outbox_events", "organisations"
  add_foreign_key "outbox_events", "schools"
  add_foreign_key "outbox_events", "users", column: "actor_id"
  add_foreign_key "permission_overrides", "memberships"
  add_foreign_key "role_assignments", "memberships"
  add_foreign_key "scheduling_routine_assignments", "scheduling_routines", column: "routine_id"
  add_foreign_key "scheduling_routine_intervals", "scheduling_routines", column: "routine_id"
  add_foreign_key "schools", "country_configurations", column: "country_code", primary_key: "country_code"
  add_foreign_key "schools", "institutional_files", column: "logo_institutional_file_id", on_delete: :nullify
  add_foreign_key "schools", "organisations"
  add_foreign_key "solid_queue_batch_executions", "solid_queue_batches", column: "batch_id", on_delete: :cascade
  add_foreign_key "solid_queue_batch_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_blocked_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_claimed_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_failed_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_ready_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_recurring_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_scheduled_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solution_entitlements", "organisations"
  add_foreign_key "solution_entitlements", "schools"
  add_foreign_key "solution_entitlements", "schools", column: ["school_id", "organisation_id"], primary_key: ["id", "organisation_id"], name: "fk_solution_entitlements_school_organisation_ancestry"
  add_foreign_key "staff_members", "campuses"
  add_foreign_key "staff_members", "organisations"
  add_foreign_key "staff_members", "schools"
  add_foreign_key "staff_members", "users"
  add_foreign_key "student_registration_drafts", "organisations"
  add_foreign_key "student_registration_drafts", "schools"
  add_foreign_key "student_registration_drafts", "students", column: "completed_student_id", on_delete: :nullify
  add_foreign_key "student_registration_drafts", "users", column: "actor_user_id"
  add_foreign_key "students", "campuses", column: "primary_campus_id", on_delete: :nullify
  add_foreign_key "students", "organisations"
  add_foreign_key "students", "schools"
  add_foreign_key "students", "schools", column: ["school_id", "organisation_id"], primary_key: ["id", "organisation_id"], name: "fk_students_school_organisation_ancestry"
  add_foreign_key "students", "users"
  add_foreign_key "subject_offerings", "academic_years"
  add_foreign_key "subject_offerings", "academic_years", column: ["academic_year_id", "school_id"], primary_key: ["id", "school_id"], name: "fk_subject_offerings_year_school_ancestry"
  add_foreign_key "subject_offerings", "class_sections"
  add_foreign_key "subject_offerings", "education_levels"
  add_foreign_key "subject_offerings", "organisations"
  add_foreign_key "subject_offerings", "schools"
  add_foreign_key "subject_offerings", "subjects"
  add_foreign_key "subjects", "organisations"
  add_foreign_key "subjects", "schools"
  add_foreign_key "teaching_assignments", "academic_years"
  add_foreign_key "teaching_assignments", "academic_years", column: ["academic_year_id", "school_id"], primary_key: ["id", "school_id"], name: "fk_teaching_assignments_year_school_ancestry"
  add_foreign_key "teaching_assignments", "class_sections"
  add_foreign_key "teaching_assignments", "organisations"
  add_foreign_key "teaching_assignments", "schools"
  add_foreign_key "teaching_assignments", "staff_members"
  add_foreign_key "teaching_assignments", "subjects"
  add_foreign_key "timetable_allocations", "timetable_time_slots", column: "time_slot_id"
  add_foreign_key "timetable_allocations", "timetable_versions", column: "version_id"
  add_foreign_key "timetable_conflicts", "timetable_versions", column: "version_id"
  add_foreign_key "timetable_generation_requests", "timetable_calendars", column: "calendar_id"
  add_foreign_key "timetable_lesson_requirements", "timetable_calendars", column: "calendar_id"
  add_foreign_key "timetable_teacher_availabilities", "timetable_calendars", column: "calendar_id"
  add_foreign_key "timetable_time_slots", "timetable_calendars", column: "calendar_id"
  add_foreign_key "timetable_versions", "timetable_calendars", column: "calendar_id"
  require_relative "finance_integrity"
  FinanceIntegrity.install(connection)
end
