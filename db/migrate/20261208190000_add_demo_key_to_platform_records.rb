# frozen_string_literal: true

class AddDemoKeyToPlatformRecords < ActiveRecord::Migration[8.1]
  def change
    add_column :organisations, :demo_key, :string
    add_column :schools, :demo_key, :string
    add_column :campuses, :demo_key, :string
    add_column :users, :demo_key, :string
    add_column :memberships, :demo_key, :string
    add_column :solution_entitlements, :demo_key, :string

    add_index :organisations, :demo_key, unique: true, where: "demo_key IS NOT NULL", name: "index_organisations_on_demo_key"
    add_index :schools, :demo_key, unique: true, where: "demo_key IS NOT NULL", name: "index_schools_on_demo_key"
    add_index :campuses, :demo_key, unique: true, where: "demo_key IS NOT NULL", name: "index_campuses_on_demo_key"
    add_index :users, :demo_key, unique: true, where: "demo_key IS NOT NULL", name: "index_users_on_demo_key"
    add_index :memberships, :demo_key, unique: true, where: "demo_key IS NOT NULL", name: "index_memberships_on_demo_key"
    add_index :solution_entitlements, :demo_key, unique: true, where: "demo_key IS NOT NULL", name: "index_solution_entitlements_on_demo_key"
  end
end
