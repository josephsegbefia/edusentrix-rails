# frozen_string_literal: true

class CreateMarketingEnquiries < ActiveRecord::Migration[8.1]
  def change
    create_table :marketing_enquiries do |t|
      t.string :kind, null: false, default: "early_access"
      t.string :full_name, null: false
      t.string :organisation_name, null: false
      t.string :country, null: false
      t.string :contact, null: false
      t.string :solution_interest
      t.string :source_path
      t.string :user_agent
      t.string :ip_digest
      t.timestamps
    end

    add_index :marketing_enquiries, :created_at
    add_index :marketing_enquiries, :kind
  end
end
