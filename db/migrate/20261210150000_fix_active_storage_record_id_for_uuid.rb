# frozen_string_literal: true

# Institutional models use UUID primary keys. Active Storage defaulted to bigint
# record_id, which truncates UUIDs and breaks has_one_attached after reload.
class FixActiveStorageRecordIdForUuid < ActiveRecord::Migration[8.1]
  def up
    # Drop uniqueness index before type change; recreate afterwards.
    if index_exists?(:active_storage_attachments, [ :record_type, :record_id, :name, :blob_id ], name: "index_active_storage_attachments_uniqueness")
      remove_index :active_storage_attachments, name: "index_active_storage_attachments_uniqueness"
    end

    # Orphaned rows with numeric truncations cannot be mapped back to UUIDs.
    execute <<~SQL.squish
      DELETE FROM active_storage_attachments
      WHERE record_type IN ('InstitutionalFile', 'ImportReview')
    SQL

    change_column :active_storage_attachments, :record_id, :string, null: false

    add_index :active_storage_attachments,
              [ :record_type, :record_id, :name, :blob_id ],
              unique: true,
              name: "index_active_storage_attachments_uniqueness"
  end


  def down
    remove_index :active_storage_attachments, name: "index_active_storage_attachments_uniqueness"
    change_column :active_storage_attachments, :record_id, :bigint, null: false, using: "NULL"
    add_index :active_storage_attachments,
              [ :record_type, :record_id, :name, :blob_id ],
              unique: true,
              name: "index_active_storage_attachments_uniqueness"
  end
end
