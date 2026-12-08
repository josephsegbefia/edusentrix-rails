# frozen_string_literal: true

# Solid Cache / Cable tables on primary for early single-Postgres staging
# (EDUSENTRIX_SOLID_ON_PRIMARY=true). Production multi-DB continues to use
# dedicated cache/cable databases via connects_to.
class CreateSolidCacheAndCableTablesForPrimary < ActiveRecord::Migration[8.1]
  def up
    unless table_exists?(:solid_cache_entries)
      create_table :solid_cache_entries do |t|
        t.binary :key, limit: 1024, null: false
        t.binary :value, limit: 536870912, null: false
        t.datetime :created_at, null: false
        t.integer :key_hash, limit: 8, null: false
        t.integer :byte_size, limit: 4, null: false
        t.index :byte_size
        t.index [ :key_hash, :byte_size ]
        t.index :key_hash, unique: true
      end
    end

    unless table_exists?(:solid_cable_messages)
      create_table :solid_cable_messages do |t|
        t.binary :channel, limit: 1024, null: false
        t.binary :payload, limit: 536870912, null: false
        t.datetime :created_at, null: false
        t.integer :channel_hash, limit: 8, null: false
        t.index :channel_hash
        t.index :created_at
      end
    end
  end

  def down
    drop_table :solid_cable_messages if table_exists?(:solid_cable_messages)
    drop_table :solid_cache_entries if table_exists?(:solid_cache_entries)
  end
end
