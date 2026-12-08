# frozen_string_literal: true

class EnableUuidAndCreateCountryConfigurations < ActiveRecord::Migration[8.1]
  def change
    enable_extension "pgcrypto" unless extension_enabled?("pgcrypto")

    create_table :country_configurations, id: :uuid do |t|
      t.string :country_code, null: false, limit: 2
      t.string :display_name, null: false
      t.string :default_currency, null: false, limit: 3
      t.string :default_locale, null: false, default: "en"
      t.string :default_timezone, null: false, default: "UTC"
      t.string :phone_country_code, null: false
      t.jsonb :education_system_metadata, null: false, default: {}
      t.boolean :commercially_supported, null: false, default: false
      t.string :status, null: false, default: "active"
      t.timestamps
    end

    add_index :country_configurations, :country_code, unique: true, name: "index_country_configurations_on_country_code"
    add_check_constraint :country_configurations,
      "country_code ~ '^[A-Z]{2}$'",
      name: "country_configurations_country_code_format"
    add_check_constraint :country_configurations,
      "default_currency ~ '^[A-Z]{3}$'",
      name: "country_configurations_currency_format"
    add_check_constraint :country_configurations,
      "status IN ('active', 'suspended', 'archived')",
      name: "country_configurations_status_allowed"
  end
end
