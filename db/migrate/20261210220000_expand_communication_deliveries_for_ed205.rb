# frozen_string_literal: true

# ED2-05 foundation: tenant/correlation fields on the delivery ledger.
# Existing OTP and invitation rows remain valid with nullable org/school.
class ExpandCommunicationDeliveriesForEd205 < ActiveRecord::Migration[8.1]
  def change
    change_table :communication_deliveries, bulk: true do |t|
      t.uuid :organisation_id
      t.uuid :school_id
      t.string :category, null: false, default: "platform_essential"
      t.string :source_type
      t.uuid :source_id
      t.string :correlation_id
      t.string :idempotency_key
    end

    add_index :communication_deliveries, :organisation_id
    add_index :communication_deliveries, :school_id
    add_index :communication_deliveries, :category
    add_index :communication_deliveries, [ :source_type, :source_id ], name: "index_communication_deliveries_on_source"
    add_index :communication_deliveries, :correlation_id
    add_index :communication_deliveries, :idempotency_key, unique: true, where: "idempotency_key IS NOT NULL"

    add_check_constraint :communication_deliveries,
                         "category IN ('platform_essential', 'transactional_institutional', 'commercial_optional')",
                         name: "communication_deliveries_category_allowed"
  end
end
