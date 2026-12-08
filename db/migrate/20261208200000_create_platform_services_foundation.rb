# frozen_string_literal: true

class CreatePlatformServicesFoundation < ActiveRecord::Migration[8.1]
  def change
    create_table :outbox_events, id: :uuid do |t|
      t.uuid :event_id, null: false
      t.string :event_type, null: false
      t.integer :schema_version, null: false, default: 1
      t.uuid :organisation_id
      t.uuid :school_id
      t.uuid :campus_id
      t.uuid :actor_id
      t.string :resource_type
      t.uuid :resource_id
      t.string :correlation_id
      t.jsonb :payload, null: false, default: {}
      t.bigint :stream_seq
      t.string :delivery_status, null: false, default: "pending"
      t.integer :attempt_count, null: false, default: 0
      t.datetime :available_at, null: false, default: -> { "CURRENT_TIMESTAMP" }
      t.datetime :claimed_at
      t.string :claimed_by
      t.datetime :delivered_at
      t.datetime :failed_at
      t.text :last_error
      t.datetime :occurred_at, null: false
      t.timestamps
    end

    add_index :outbox_events, :event_id, unique: true
    add_index :outbox_events, [ :delivery_status, :available_at ], name: "index_outbox_events_claimable"
    add_index :outbox_events, [ :school_id, :stream_seq ], unique: true, where: "school_id IS NOT NULL AND stream_seq IS NOT NULL", name: "index_outbox_events_school_stream_seq"
    add_index :outbox_events, :organisation_id
    add_index :outbox_events, :correlation_id
    add_foreign_key :outbox_events, :organisations
    add_foreign_key :outbox_events, :schools
    add_foreign_key :outbox_events, :campuses
    add_foreign_key :outbox_events, :users, column: :actor_id
    add_check_constraint :outbox_events,
      "delivery_status IN ('pending','claimed','delivered','failed','dead')",
      name: "outbox_events_delivery_status_allowed"

    create_table :background_tasks, id: :uuid do |t|
      t.string :task_type, null: false
      t.string :status, null: false, default: "queued"
      t.uuid :organisation_id
      t.uuid :school_id
      t.uuid :actor_id
      t.string :correlation_id
      t.string :queue_name, null: false, default: "default"
      t.string :active_job_id
      t.integer :progress_percent
      t.string :progress_stage
      t.boolean :progress_measurable, null: false, default: false
      t.jsonb :input_payload, null: false, default: {}
      t.jsonb :result_payload, null: false, default: {}
      t.text :error_message
      t.datetime :queued_at, null: false
      t.datetime :started_at
      t.datetime :completed_at
      t.datetime :cancelled_at
      t.timestamps
    end

    add_index :background_tasks, :status
    add_index :background_tasks, :task_type
    add_index :background_tasks, :organisation_id
    add_index :background_tasks, :school_id
    add_index :background_tasks, :actor_id
    add_foreign_key :background_tasks, :organisations
    add_foreign_key :background_tasks, :schools
    add_foreign_key :background_tasks, :users, column: :actor_id
    add_check_constraint :background_tasks,
      "status IN ('queued','running','completed','failed','cancelled')",
      name: "background_tasks_status_allowed"
    add_check_constraint :background_tasks,
      "progress_percent IS NULL OR (progress_percent >= 0 AND progress_percent <= 100)",
      name: "background_tasks_progress_range"

    create_table :audit_events, id: :uuid do |t|
      t.uuid :actor_id
      t.uuid :organisation_id
      t.uuid :school_id
      t.uuid :campus_id
      t.string :action, null: false
      t.string :resource_type, null: false
      t.uuid :resource_id
      t.string :correlation_id
      t.string :request_id
      t.string :outcome, null: false, default: "success"
      t.jsonb :metadata, null: false, default: {}
      t.datetime :occurred_at, null: false
      t.timestamps
    end

    add_index :audit_events, :occurred_at
    add_index :audit_events, [ :resource_type, :resource_id ]
    add_index :audit_events, :organisation_id
    add_index :audit_events, :school_id
    add_index :audit_events, :actor_id
    add_foreign_key :audit_events, :users, column: :actor_id
    add_foreign_key :audit_events, :organisations
    add_foreign_key :audit_events, :schools
    add_check_constraint :audit_events,
      "outcome IN ('success','failure','rejected')",
      name: "audit_events_outcome_allowed"

    create_table :notifications, id: :uuid do |t|
      t.uuid :recipient_id, null: false
      t.uuid :organisation_id
      t.uuid :school_id
      t.string :category, null: false
      t.string :title, null: false
      t.text :body, null: false
      t.string :resource_type
      t.uuid :resource_id
      t.string :dedupe_key
      t.datetime :read_at
      t.timestamps
    end

    add_index :notifications, [ :recipient_id, :created_at ]
    add_index :notifications, :organisation_id
    add_index :notifications, :school_id
    add_index :notifications, :dedupe_key, unique: true, where: "dedupe_key IS NOT NULL"
    add_foreign_key :notifications, :users, column: :recipient_id
    add_foreign_key :notifications, :organisations
    add_foreign_key :notifications, :schools

    create_table :institutional_files, id: :uuid do |t|
      t.uuid :organisation_id, null: false
      t.uuid :school_id
      t.uuid :uploaded_by_id
      t.string :purpose, null: false, default: "general"
      t.string :original_filename, null: false
      t.string :content_type, null: false
      t.bigint :byte_size, null: false, default: 0
      t.string :status, null: false, default: "available"
      t.timestamps
    end

    add_index :institutional_files, :organisation_id
    add_index :institutional_files, :school_id
    add_foreign_key :institutional_files, :organisations
    add_foreign_key :institutional_files, :schools
    add_foreign_key :institutional_files, :users, column: :uploaded_by_id
    add_check_constraint :institutional_files,
      "status IN ('available','quarantined','deleted')",
      name: "institutional_files_status_allowed"

    create_table :event_processing_receipts, id: :uuid do |t|
      t.uuid :event_id, null: false
      t.string :consumer_key, null: false
      t.datetime :processed_at, null: false
      t.timestamps
    end

    add_index :event_processing_receipts, [ :event_id, :consumer_key ], unique: true,
              name: "index_event_processing_receipts_unique"
  end
end
