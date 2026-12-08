# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_08_170000) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "marketing_enquiries", force: :cascade do |t|
    t.string "kind", default: "early_access", null: false
    t.string "full_name", null: false
    t.string "organisation_name", null: false
    t.string "country", null: false
    t.string "contact", null: false
    t.string "solution_interest"
    t.string "source_path"
    t.string "user_agent"
    t.string "ip_digest"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "product_interest"
    t.index ["created_at"], name: "index_marketing_enquiries_on_created_at"
    t.index ["kind"], name: "index_marketing_enquiries_on_kind"
  end
end
