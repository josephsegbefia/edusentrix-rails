# frozen_string_literal: true

class CreateImportReviews < ActiveRecord::Migration[8.1]
  def change
    create_table :import_reviews, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.uuid :actor_id, null: false
      t.uuid :membership_id, null: false
      t.uuid :organisation_id, null: false
      t.uuid :school_id, null: false
      t.uuid :background_task_id
      t.string :import_type, null: false
      t.string :file_digest, null: false
      t.string :status, null: false, default: "staged"
      t.integer :revision, null: false, default: 0
      t.jsonb :mapping, null: false, default: {}
      t.jsonb :row_summary, null: false, default: {}
      t.jsonb :error_messages, null: false, default: []
      t.jsonb :sample_rows, null: false, default: []
      t.jsonb :unsupported_columns, null: false, default: []
      t.datetime :expires_at, null: false
      t.datetime :confirmed_at
      t.datetime :completed_at
      t.timestamps
    end

    add_index :import_reviews, :actor_id
    add_index :import_reviews, :membership_id
    add_index :import_reviews, :organisation_id
    add_index :import_reviews, :school_id
    add_index :import_reviews, :background_task_id
    add_index :import_reviews, :expires_at
    add_index :import_reviews, :status
    add_foreign_key :import_reviews, :users, column: :actor_id
    add_foreign_key :import_reviews, :memberships
    add_foreign_key :import_reviews, :organisations
    add_foreign_key :import_reviews, :schools
    add_foreign_key :import_reviews, :background_tasks
    add_check_constraint :import_reviews,
      "import_type IN ('students','staff')",
      name: "import_reviews_import_type_allowed"
    add_check_constraint :import_reviews,
      "status IN ('staged','confirmed','processing','completed','failed','expired','cancelled')",
      name: "import_reviews_status_allowed"
  end
end