# frozen_string_literal: true

require_relative "../finance_integrity"

class Ed208aFinanceFoundation < ActiveRecord::Migration[8.1]
  def change
    create_table :finance_entities, id: :uuid do |t|
      t.references :school, type: :uuid, null: false, foreign_key: true, index: { unique: true }
      t.string :legal_name, null: false
      t.timestamps
    end

    create_table :finance_books, id: :uuid do |t|
      t.references :entity, type: :uuid, null: false, foreign_key: { to_table: :finance_entities }, index: { unique: true }
      t.string :country, null: false
      t.string :currency, null: false
      t.integer :currency_precision, null: false
      t.string :configuration_version, null: false
      t.date :financial_year_start, null: false
      t.timestamps
    end
    add_check_constraint :finance_books, "currency ~ '^[A-Z]{3}$' AND currency_precision BETWEEN 0 AND 6", name: "finance_book_currency"

    create_table :finance_accounts, id: :uuid do |t|
      t.references :book, type: :uuid, null: false, foreign_key: { to_table: :finance_books }
      t.uuid :parent_id
      t.string :code, null: false
      t.string :name, null: false
      t.string :classification, null: false
      t.string :usage, null: false, default: "general"
      t.boolean :posting, null: false, default: true
      t.boolean :active, null: false, default: true
      t.timestamps
    end
    add_index :finance_accounts, %i[book_id code], unique: true
    add_index :finance_accounts, %i[book_id id], unique: true
    add_check_constraint :finance_accounts, "classification IN ('asset','liability','equity','income','expense') AND usage IN ('general','control','clearing') AND id <> parent_id", name: "finance_account_kind"
    add_foreign_key :finance_accounts, :finance_accounts, column: %i[book_id parent_id], primary_key: %i[book_id id]

    create_table :finance_periods, id: :uuid do |t|
      t.references :book, type: :uuid, null: false, foreign_key: { to_table: :finance_books }
      t.date :starts_on, null: false
      t.date :ends_on, null: false
      t.boolean :closed, null: false, default: false
      t.uuid :latest_decision_id
      t.timestamps
    end
    add_index :finance_periods, %i[book_id id], unique: true
    add_check_constraint :finance_periods, "ends_on >= starts_on AND (NOT closed OR latest_decision_id IS NOT NULL)", name: "finance_period_bounds"
    reversible do |direction|
      direction.up { enable_extension "btree_gist" }
    end
    add_exclusion_constraint :finance_periods, "book_id WITH =, daterange(starts_on, ends_on, '[]') WITH &&", using: :gist, name: "finance_period_no_overlap"

    create_table :finance_treasury_accounts, id: :uuid do |t|
      t.references :book, type: :uuid, null: false, foreign_key: { to_table: :finance_books }
      t.references :campus, type: :uuid, foreign_key: true
      t.uuid :account_id, null: false
      t.string :name, null: false
      t.string :kind, null: false
      t.string :institution
      t.string :identifier_suffix, limit: 4
      t.boolean :restricted, null: false, default: false
      t.string :status, null: false, default: "unverified"
      t.timestamps
    end
    add_index :finance_treasury_accounts, :account_id, unique: true
    add_index :finance_treasury_accounts, %i[book_id id], unique: true
    add_foreign_key :finance_treasury_accounts, :finance_accounts, column: %i[book_id account_id], primary_key: %i[book_id id]
    add_check_constraint :finance_treasury_accounts, "(identifier_suffix IS NULL OR identifier_suffix ~ '^[0-9]{4}$') AND kind IN ('bank','mobile_money','cash_office','petty_cash','provider_clearing','other') AND status IN ('unverified','archived')", name: "finance_treasury_kind"

    create_table :finance_requests, id: :uuid do |t|
      t.references :book, type: :uuid, null: false, foreign_key: { to_table: :finance_books }
      t.references :maker, type: :uuid, null: false, foreign_key: { to_table: :users }
      t.references :reviewer, type: :uuid, foreign_key: { to_table: :users }
      t.references :evidence, type: :uuid, foreign_key: { to_table: :institutional_files }
      t.references :assignee, type: :uuid, foreign_key: { to_table: :memberships }
      t.string :kind, null: false
      t.string :status, null: false, default: "draft"
      t.string :reason, null: false, limit: 500
      t.jsonb :payload, null: false, default: {}
      t.integer :version, null: false, default: 1
      t.string :reviewed_digest
      t.string :review_note, limit: 500
      t.datetime :reviewed_at
      t.datetime :executed_at
      t.date :due_on
      t.string :priority, null: false, default: "normal"
      t.timestamps
    end
    add_index :finance_requests, %i[book_id id], unique: true
    add_check_constraint :finance_requests, "maker_id IS DISTINCT FROM reviewer_id AND version >= 1 AND status IN ('draft','submitted','under_review','changes_requested','approved','rejected','withdrawn','expired','executed') AND (status NOT IN ('approved','executed') OR (reviewer_id IS NOT NULL AND reviewed_digest IS NOT NULL AND reviewed_at IS NOT NULL))", name: "finance_request_lifecycle"
    add_foreign_key :finance_periods, :finance_requests, column: %i[book_id latest_decision_id], primary_key: %i[book_id id]

    create_table :finance_grants, id: :uuid do |t|
      t.references :book, type: :uuid, null: false, foreign_key: { to_table: :finance_books }
      t.references :membership, type: :uuid, null: false, foreign_key: true
      t.references :campus, type: :uuid, foreign_key: true
      t.uuid :treasury_account_id
      t.string :role, null: false
      t.jsonb :permissions, null: false, default: []
      t.bigint :approval_limit_minor
      t.datetime :revoked_at
      t.timestamps
    end
    add_foreign_key :finance_grants, :finance_treasury_accounts, column: %i[book_id treasury_account_id], primary_key: %i[book_id id]
    add_check_constraint :finance_grants, "approval_limit_minor IS NULL OR approval_limit_minor > 0", name: "finance_grant_limit_positive"

    create_table :finance_journals, id: :uuid do |t|
      t.references :book, type: :uuid, null: false, foreign_key: { to_table: :finance_books }
      t.uuid :period_id, null: false
      t.uuid :request_id, null: false
      t.uuid :reversal_of_id
      t.string :kind, null: false
      t.string :source_reference, null: false
      t.string :currency, null: false
      t.date :posting_on, null: false
      t.datetime :posted_at
      t.timestamps
    end
    add_index :finance_journals, %i[book_id id], unique: true
    add_index :finance_journals, :request_id, unique: true
    add_index :finance_journals, :reversal_of_id, unique: true
    add_index :finance_journals, %i[book_id kind source_reference], unique: true
    add_index :finance_journals, :book_id, unique: true, where: "kind = 'opening'", name: "finance_one_opening_per_book"
    add_foreign_key :finance_journals, :finance_journals, column: %i[book_id reversal_of_id], primary_key: %i[book_id id]
    add_foreign_key :finance_journals, :finance_periods, column: %i[book_id period_id], primary_key: %i[book_id id]
    add_foreign_key :finance_journals, :finance_requests, column: %i[book_id request_id], primary_key: %i[book_id id]
    add_check_constraint :finance_journals, "kind IN ('manual','opening','reversal') AND (kind = 'reversal') = (reversal_of_id IS NOT NULL)", name: "finance_journal_kind"

    create_table :finance_lines, id: :uuid do |t|
      t.references :book, type: :uuid, null: false, foreign_key: { to_table: :finance_books }
      t.uuid :journal_id, null: false
      t.uuid :account_id, null: false
      t.string :side, null: false
      t.bigint :amount_minor, null: false
    end
    add_foreign_key :finance_lines, :finance_journals, column: %i[book_id journal_id], primary_key: %i[book_id id]
    add_foreign_key :finance_lines, :finance_accounts, column: %i[book_id account_id], primary_key: %i[book_id id]
    add_index :finance_lines, :journal_id
    add_index :finance_lines, :account_id
    add_check_constraint :finance_lines, "amount_minor > 0 AND side IN ('debit','credit')", name: "finance_line_amount"

    reversible do |direction|
      direction.up { FinanceIntegrity.install(connection) }
      direction.down { FinanceIntegrity.remove(connection) }
    end
  end
end
