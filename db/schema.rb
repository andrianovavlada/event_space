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

ActiveRecord::Schema[8.1].define(version: 2026_11_27_150000) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "active_storage_attachments", force: :cascade do |t|
    t.string "name", null: false
    t.string "record_type", null: false
    t.bigint "record_id", null: false
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.string "key", null: false
    t.string "filename", null: false
    t.string "content_type"
    t.text "metadata"
    t.string "service_name", null: false
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.datetime "created_at", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "booking_statuses", force: :cascade do |t|
    t.string "name", null: false
    t.string "code", null: false
    t.text "description"
    t.index ["code"], name: "index_booking_statuses_on_code", unique: true
    t.index ["name"], name: "index_booking_statuses_on_name", unique: true
  end

  create_table "bookings", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "venue_id", null: false
    t.datetime "start_at", null: false
    t.datetime "end_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "booking_status_id", null: false
    t.integer "guest_count"
    t.string "event_name"
    t.text "comment"
    t.decimal "total_price", precision: 12, scale: 2
    t.text "admin_comment"
    t.index ["booking_status_id"], name: "index_bookings_on_booking_status_id"
    t.index ["user_id"], name: "index_bookings_on_user_id"
    t.index ["venue_id", "booking_status_id", "start_at"], name: "index_bookings_on_venue_id_and_booking_status_id_and_start_at"
    t.index ["venue_id"], name: "index_bookings_on_venue_id"
    t.check_constraint "end_at > start_at", name: "bookings_time_order"
    t.check_constraint "guest_count > 0", name: "bookings_positive_guest_count"
    t.check_constraint "total_price >= 0::numeric", name: "bookings_nonnegative_total_price"
  end

  create_table "cities", force: :cascade do |t|
    t.string "name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["name"], name: "index_cities_on_name", unique: true
  end

  create_table "equipment", force: :cascade do |t|
    t.string "name", null: false
    t.text "description"
    t.index ["name"], name: "index_equipment_on_name", unique: true
  end

  create_table "favorites", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "venue_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id", "venue_id"], name: "index_favorites_on_user_id_and_venue_id", unique: true
    t.index ["venue_id"], name: "index_favorites_on_venue_id"
  end

  create_table "reviews", force: :cascade do |t|
    t.bigint "venue_id", null: false
    t.bigint "user_id", null: false
    t.integer "rating", null: false
    t.text "body", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "booking_id", null: false
    t.index ["booking_id"], name: "index_reviews_on_booking_id", unique: true
    t.index ["user_id"], name: "index_reviews_on_user_id"
    t.index ["venue_id"], name: "index_reviews_on_venue_id"
    t.check_constraint "rating >= 1 AND rating <= 5", name: "reviews_rating_range"
  end

  create_table "roles", force: :cascade do |t|
    t.string "name", null: false
    t.string "code", null: false
    t.text "description"
    t.index ["code"], name: "index_roles_on_code", unique: true
    t.index ["name"], name: "index_roles_on_name", unique: true
    t.check_constraint "code::text = ANY (ARRAY['client'::character varying, 'admin'::character varying]::text[])", name: "roles_client_or_admin"
  end

  create_table "users", force: :cascade do |t|
    t.string "name", null: false
    t.string "email", null: false
    t.string "password_digest", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "phone"
    t.bigint "role_id", null: false
    t.index "lower(btrim((email)::text))", name: "index_users_on_normalized_email", unique: true
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["role_id"], name: "index_users_on_role_id"
  end

  create_table "venue_equipment", force: :cascade do |t|
    t.bigint "venue_id", null: false
    t.bigint "equipment_id", null: false
    t.index ["equipment_id"], name: "index_venue_equipment_on_equipment_id"
    t.index ["venue_id", "equipment_id"], name: "index_venue_equipment_on_venue_id_and_equipment_id", unique: true
  end

  create_table "venue_types", force: :cascade do |t|
    t.string "name", null: false
    t.text "description"
    t.index ["name"], name: "index_venue_types_on_name", unique: true
  end

  create_table "venues", force: :cascade do |t|
    t.string "name", null: false
    t.string "address", null: false
    t.integer "capacity", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "city_id", null: false
    t.text "description", null: false
    t.decimal "hourly_rate", precision: 12, scale: 2, null: false
    t.bigint "venue_type_id", null: false
    t.boolean "is_active", default: true, null: false
    t.index ["city_id"], name: "index_venues_on_city_id"
    t.index ["venue_type_id"], name: "index_venues_on_venue_type_id"
    t.check_constraint "capacity > 0", name: "venues_positive_capacity"
    t.check_constraint "hourly_rate >= 0::numeric", name: "venues_hourly_rate_nonnegative"
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "bookings", "booking_statuses"
  add_foreign_key "bookings", "users"
  add_foreign_key "bookings", "venues"
  add_foreign_key "favorites", "users"
  add_foreign_key "favorites", "venues"
  add_foreign_key "reviews", "bookings"
  add_foreign_key "reviews", "users"
  add_foreign_key "reviews", "venues"
  add_foreign_key "users", "roles"
  add_foreign_key "venue_equipment", "equipment"
  add_foreign_key "venue_equipment", "venues"
  add_foreign_key "venues", "cities"
  add_foreign_key "venues", "venue_types"
end
