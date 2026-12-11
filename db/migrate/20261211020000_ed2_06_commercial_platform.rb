# frozen_string_literal: true

# ED2-06 commercial platform foundation. Additive only — does not seed owner DB
# with subscriptions, invoices, or published prices.
class Ed206CommercialPlatform < ActiveRecord::Migration[8.1]
  def change
    create_table :commercial_products, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.string :solution_key, null: false
      t.string :publication_status, null: false, default: "draft"
      t.string :purchase_status, null: false, default: "unavailable"
      t.string :regional_availability, null: false, default: "global"
      t.jsonb :metadata, null: false, default: {}
      t.timestamps
    end
    add_index :commercial_products, :solution_key, unique: true
    add_check_constraint :commercial_products,
                         "publication_status IN ('draft','published','retired')",
                         name: "commercial_products_publication_status"
    add_check_constraint :commercial_products,
                         "purchase_status IN ('unavailable','discovery','purchasable')",
                         name: "commercial_products_purchase_status"

    create_table :commercial_price_books, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.string :code, null: false
      t.string :name, null: false
      t.string :market_code, null: false
      t.string :currency, null: false, limit: 3
      t.integer :version, null: false, default: 1
      t.string :status, null: false, default: "draft"
      t.date :effective_from
      t.date :effective_to
      t.text :notes
      t.timestamps
    end
    add_index :commercial_price_books, [ :code, :version ], unique: true
    add_check_constraint :commercial_price_books,
                         "status IN ('draft','published','retired')",
                         name: "commercial_price_books_status"

    create_table :commercial_prices, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.uuid :price_book_id, null: false
      t.string :solution_key, null: false
      t.string :size_band, null: false, default: "up_to_200"
      t.string :billing_interval, null: false
      t.integer :interval_count, null: false, default: 1
      t.bigint :unit_amount_minor, null: false
      t.string :pricing_model, null: false, default: "flat"
      t.jsonb :metadata, null: false, default: {}
      t.timestamps
    end
    add_index :commercial_prices,
              [ :price_book_id, :solution_key, :size_band, :billing_interval, :interval_count ],
              unique: true,
              name: "index_commercial_prices_identity"
    add_foreign_key :commercial_prices, :commercial_price_books, column: :price_book_id

    create_table :commercial_bundles, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.string :code, null: false
      t.string :name, null: false
      t.string :status, null: false, default: "draft"
      t.string :market_code
      t.string :pricing_mode, null: false, default: "fixed"
      t.bigint :fixed_amount_minor
      t.string :currency, limit: 3
      t.decimal :percent_discount, precision: 5, scale: 2
      t.date :effective_from
      t.date :effective_to
      t.jsonb :solution_keys, null: false, default: []
      t.timestamps
    end
    add_index :commercial_bundles, :code, unique: true

    create_table :commercial_promotions, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.string :code, null: false
      t.string :name, null: false
      t.string :status, null: false, default: "draft"
      t.string :promotion_type, null: false
      t.decimal :percent_off, precision: 5, scale: 2
      t.bigint :amount_off_minor
      t.string :currency, limit: 3
      t.integer :redemption_limit
      t.integer :redemption_count, null: false, default: 0
      t.datetime :starts_at
      t.datetime :ends_at
      t.jsonb :eligibility, null: false, default: {}
      t.timestamps
    end
    add_index :commercial_promotions, :code, unique: true

    create_table :commercial_billing_accounts, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.uuid :organisation_id, null: false
      t.uuid :school_id
      t.string :currency, null: false, limit: 3, default: "GHS"
      t.string :market_code, null: false, default: "GH"
      t.string :status, null: false, default: "active"
      t.timestamps
    end
    add_index :commercial_billing_accounts, [ :organisation_id, :school_id ], unique: true, name: "index_commercial_billing_accounts_scope"

    create_table :commercial_quotes, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.uuid :billing_account_id, null: false
      t.uuid :organisation_id, null: false
      t.uuid :school_id
      t.uuid :actor_id
      t.uuid :price_book_id, null: false
      t.string :currency, null: false, limit: 3
      t.string :size_basis, null: false
      t.string :size_band, null: false
      t.integer :declared_size
      t.integer :measured_size
      t.integer :billable_size
      t.string :billing_interval, null: false
      t.integer :interval_count, null: false, default: 1
      t.jsonb :line_items, null: false, default: []
      t.bigint :subtotal_minor, null: false
      t.bigint :discount_minor, null: false, default: 0
      t.bigint :tax_minor, null: false, default: 0
      t.bigint :total_minor, null: false
      t.string :status, null: false, default: "open"
      t.datetime :expires_at, null: false
      t.string :idempotency_key
      t.timestamps
    end
    add_index :commercial_quotes, :idempotency_key, unique: true, where: "idempotency_key IS NOT NULL"
    add_foreign_key :commercial_quotes, :commercial_billing_accounts, column: :billing_account_id
    add_foreign_key :commercial_quotes, :commercial_price_books, column: :price_book_id

    create_table :commercial_subscriptions, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.uuid :billing_account_id, null: false
      t.uuid :organisation_id, null: false
      t.uuid :school_id
      t.string :status, null: false, default: "pending_activation"
      t.string :scope_type, null: false, default: "school"
      t.datetime :current_period_start
      t.datetime :current_period_end
      t.datetime :cancel_at
      t.datetime :canceled_at
      t.datetime :trial_ends_at
      t.uuid :source_quote_id
      t.string :idempotency_key
      t.jsonb :metadata, null: false, default: {}
      t.timestamps
    end
    add_index :commercial_subscriptions, :idempotency_key, unique: true, where: "idempotency_key IS NOT NULL"
    add_foreign_key :commercial_subscriptions, :commercial_billing_accounts, column: :billing_account_id

    create_table :commercial_subscription_items, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.uuid :subscription_id, null: false
      t.string :solution_key, null: false
      t.bigint :unit_amount_minor, null: false
      t.string :currency, null: false, limit: 3
      t.string :billing_interval, null: false
      t.integer :quantity, null: false, default: 1
      t.uuid :price_id
      t.jsonb :price_snapshot, null: false, default: {}
      t.timestamps
    end
    add_index :commercial_subscription_items, [ :subscription_id, :solution_key ], unique: true, name: "index_commercial_subscription_items_unique"
    add_foreign_key :commercial_subscription_items, :commercial_subscriptions, column: :subscription_id

    create_table :commercial_invoices, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.uuid :billing_account_id, null: false
      t.uuid :organisation_id, null: false
      t.uuid :school_id
      t.uuid :subscription_id
      t.uuid :quote_id
      t.string :invoice_number, null: false
      t.string :currency, null: false, limit: 3
      t.bigint :subtotal_minor, null: false
      t.bigint :discount_minor, null: false, default: 0
      t.bigint :tax_minor, null: false, default: 0
      t.bigint :total_minor, null: false
      t.bigint :amount_paid_minor, null: false, default: 0
      t.string :status, null: false, default: "draft"
      t.datetime :finalized_at
      t.datetime :due_at
      t.jsonb :line_items, null: false, default: []
      t.jsonb :price_snapshots, null: false, default: []
      t.timestamps
    end
    add_index :commercial_invoices, :invoice_number, unique: true
    add_foreign_key :commercial_invoices, :commercial_billing_accounts, column: :billing_account_id

    create_table :commercial_payments, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.uuid :invoice_id, null: false
      t.uuid :organisation_id, null: false
      t.string :provider, null: false
      t.string :provider_reference
      t.string :status, null: false, default: "initiated"
      t.string :currency, null: false, limit: 3
      t.bigint :amount_minor, null: false
      t.string :environment, null: false, default: "test"
      t.string :idempotency_key, null: false
      t.datetime :verified_at
      t.jsonb :provider_payload, null: false, default: {}
      t.timestamps
    end
    add_index :commercial_payments, :idempotency_key, unique: true
    add_index :commercial_payments, [ :provider, :provider_reference ], unique: true, where: "provider_reference IS NOT NULL"
    add_foreign_key :commercial_payments, :commercial_invoices, column: :invoice_id

    create_table :commercial_allowance_policies, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.string :code, null: false
      t.string :name, null: false
      t.string :status, null: false, default: "draft"
      t.string :scope, null: false, default: "core_free"
      t.jsonb :limits, null: false, default: {}
      t.boolean :unlimited, null: false, default: false
      t.timestamps
    end
    add_index :commercial_allowance_policies, :code, unique: true

    change_table :solution_entitlements, bulk: true do |t|
      t.uuid :subscription_id
      t.string :source, default: "manual"
      t.datetime :starts_at
      t.datetime :ends_at
      t.string :access_mode, default: "full"
    end
    add_index :solution_entitlements, :subscription_id
  end
end
