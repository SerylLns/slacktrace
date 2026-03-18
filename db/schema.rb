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

ActiveRecord::Schema[8.1].define(version: 2026_03_18_170002) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"
  enable_extension "pg_trgm"
  enable_extension "unaccent"

  create_table "settings", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "key", null: false
    t.datetime "updated_at", null: false
    t.text "value"
    t.index ["key"], name: "index_settings_on_key", unique: true
  end

  create_table "slack_sync_states", force: :cascade do |t|
    t.string "channel_id", null: false
    t.datetime "created_at", null: false
    t.datetime "last_sync_at"
    t.datetime "updated_at", null: false
    t.index ["channel_id"], name: "index_slack_sync_states_on_channel_id", unique: true
  end

  create_table "slack_users", force: :cascade do |t|
    t.string "avatar_url"
    t.datetime "created_at", null: false
    t.string "display_name"
    t.string "slack_user_id", null: false
    t.datetime "updated_at", null: false
    t.index ["slack_user_id"], name: "index_slack_users_on_slack_user_id", unique: true
  end

  create_table "ticket_attachments", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "file_name"
    t.string "file_type"
    t.string "file_url", null: false
    t.string "thumb_url"
    t.bigint "ticket_id", null: false
    t.datetime "updated_at", null: false
    t.index ["ticket_id"], name: "index_ticket_attachments_on_ticket_id"
  end

  create_table "ticket_comments", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.boolean "internal", default: false, null: false
    t.string "slack_ts"
    t.string "slack_user_id"
    t.text "text"
    t.bigint "ticket_id", null: false
    t.datetime "updated_at", null: false
    t.string "user_name"
    t.index ["ticket_id"], name: "index_ticket_comments_on_ticket_id"
  end

  create_table "ticket_events", force: :cascade do |t|
    t.string "actor"
    t.datetime "created_at", null: false
    t.jsonb "details", default: {}
    t.string "event_type", null: false
    t.bigint "ticket_id", null: false
    t.datetime "updated_at", null: false
    t.index ["ticket_id"], name: "index_ticket_events_on_ticket_id"
  end

  create_table "tickets", force: :cascade do |t|
    t.string "assigned_to"
    t.string "channel", null: false
    t.string "channel_name"
    t.string "client"
    t.datetime "created_at", null: false
    t.integer "priority", default: 3, null: false
    t.datetime "resolved_at"
    t.string "slack_ts", null: false
    t.datetime "snoozed_until"
    t.integer "status", default: 0, null: false
    t.string "tags", default: [], array: true
    t.text "text"
    t.datetime "updated_at", null: false
    t.string "user_id"
    t.string "user_name"
    t.index ["assigned_to"], name: "idx_tickets_assigned_to_trgm", opclass: :gin_trgm_ops, using: :gin
    t.index ["channel"], name: "index_tickets_on_channel"
    t.index ["client"], name: "idx_tickets_client_trgm", opclass: :gin_trgm_ops, using: :gin
    t.index ["client"], name: "index_tickets_on_client"
    t.index ["slack_ts"], name: "index_tickets_on_slack_ts", unique: true
    t.index ["status"], name: "index_tickets_on_status"
    t.index ["tags"], name: "index_tickets_on_tags", using: :gin
    t.index ["text"], name: "idx_tickets_text_trgm", opclass: :gin_trgm_ops, using: :gin
    t.index ["user_name"], name: "idx_tickets_user_name_trgm", opclass: :gin_trgm_ops, using: :gin
  end

  create_table "users", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "email", null: false
    t.datetime "invitation_accepted_at"
    t.datetime "invitation_sent_at"
    t.string "invitation_token"
    t.string "name", null: false
    t.string "password_digest", null: false
    t.integer "role", default: 2, null: false
    t.string "slack_user_id"
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["invitation_token"], name: "index_users_on_invitation_token", unique: true
  end

  add_foreign_key "ticket_attachments", "tickets"
  add_foreign_key "ticket_comments", "tickets"
  add_foreign_key "ticket_events", "tickets"
end
