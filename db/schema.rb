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

ActiveRecord::Schema[7.0].define(version: 2025_05_07_074826) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_stat_statements"
  enable_extension "plpgsql"
  enable_extension "unaccent"

  create_table "account_aliases", force: :cascade do |t|
    t.bigint "account_id"
    t.string "acct", default: "", null: false
    t.string "uri", default: "", null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["account_id"], name: "index_account_aliases_on_account_id", using: :lsm
  end

  create_table "account_balances", force: :cascade do |t|
    t.bigint "account_id"
    t.bigint "balance", default: 0
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "pending_balance", default: 0
    t.index ["account_id"], name: "index_account_balances_on_account_id", using: :lsm
  end

  create_table "account_categories", force: :cascade do |t|
    t.bigint "category_id", null: false
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_account_categories_on_account_id", using: :lsm
    t.index ["category_id"], name: "index_account_categories_on_category_id", using: :lsm
  end

  create_table "account_conversations", force: :cascade do |t|
    t.bigint "account_id"
    t.bigint "conversation_id"
    t.bigint "participant_account_ids", default: [], null: false, array: true
    t.bigint "status_ids", default: [], null: false, array: true
    t.bigint "last_status_id"
    t.integer "lock_version", default: 0, null: false
    t.boolean "unread", default: false, null: false
    t.index ["conversation_id"], name: "index_account_conversations_on_conversation_id", using: :lsm
  end

  create_table "account_deletion_requests", force: :cascade do |t|
    t.bigint "account_id"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["account_id"], name: "index_account_deletion_requests_on_account_id", using: :lsm
  end

  create_table "account_display_fields", force: :cascade do |t|
    t.string "field"
    t.bigint "account_general_information_id"
    t.integer "visibility"
    t.index ["account_general_information_id", "field"], name: "by_information_field", unique: true, using: :lsm
    t.index ["account_general_information_id"], name: "index_account_display_fields_on_account_general_information_id", using: :lsm
  end

  create_table "account_domain_blocks", force: :cascade do |t|
    t.string "domain"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.bigint "account_id"
    t.index ["account_id", "domain"], name: "index_account_domain_blocks_on_account_id_and_domain", unique: true, using: :lsm
  end

  create_table "account_featured_contents", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.string "title", null: false
    t.integer "media_count"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "banner_id"
    t.index ["banner_id"], name: "index_account_featured_contents_on_banner_id", using: :lsm
  end

  create_table "account_general_informations", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.text "description"
    t.text "address"
    t.integer "gender"
    t.integer "birth_date"
    t.integer "birth_month"
    t.integer "birth_year"
    t.string "other_name"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "phone_number"
    t.bigint "place_live_id"
    t.bigint "hometown_id"
    t.index ["hometown_id"], name: "index_account_general_informations_on_hometown_id", using: :lsm
    t.index ["phone_number"], name: "index_account_general_informations_on_phone_number", unique: true, using: :lsm
    t.index ["place_live_id"], name: "index_account_general_informations_on_place_live_id", using: :lsm
  end

  create_table "account_migrations", force: :cascade do |t|
    t.bigint "account_id"
    t.string "acct", default: "", null: false
    t.bigint "followers_count", default: 0, null: false
    t.bigint "target_account_id"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["account_id"], name: "index_account_migrations_on_account_id", using: :lsm
    t.index ["target_account_id"], name: "index_account_migrations_on_target_account_id", using: :lsm
  end

  create_table "account_moderation_notes", force: :cascade do |t|
    t.text "content", null: false
    t.bigint "account_id", null: false
    t.bigint "target_account_id", null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["account_id"], name: "index_account_moderation_notes_on_account_id", using: :lsm
    t.index ["target_account_id"], name: "index_account_moderation_notes_on_target_account_id", using: :lsm
  end

  create_table "account_notes", force: :cascade do |t|
    t.bigint "account_id"
    t.bigint "target_account_id"
    t.text "comment", null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["account_id", "target_account_id"], name: "index_account_notes_on_account_id_and_target_account_id", unique: true, using: :lsm
    t.index ["target_account_id"], name: "index_account_notes_on_target_account_id", using: :lsm
  end

  create_table "account_pins", force: :cascade do |t|
    t.bigint "account_id"
    t.bigint "target_account_id"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["account_id", "target_account_id"], name: "index_account_pins_on_account_id_and_target_account_id", unique: true, using: :lsm
    t.index ["target_account_id"], name: "index_account_pins_on_target_account_id", using: :lsm
  end

  create_table "account_post_categories", force: :cascade do |t|
    t.bigint "category_id"
    t.bigint "post_category_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["category_id"], name: "index_account_post_categories_on_category_id", using: :lsm
    t.index ["post_category_id"], name: "index_account_post_categories_on_post_category_id", using: :lsm
  end

  create_table "account_relationships", force: :cascade do |t|
    t.bigint "account_id"
    t.bigint "partner_id"
    t.bigint "relationship_category_id"
    t.date "start_date"
    t.integer "visibility"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "status"
    t.index ["account_id"], name: "index_account_relationships_on_account_id", unique: true, using: :lsm
  end

  create_table "account_request_certifications", force: :cascade do |t|
    t.bigint "account_id"
    t.text "description", null: false
    t.string "status", null: false
    t.bigint "staff_id"
    t.string "note"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "account_approve_id"
    t.index ["account_approve_id"], name: "index_account_request_certifications_on_account_approve_id", using: :lsm
    t.index ["account_id"], name: "index_account_request_certifications_on_account_id", using: :lsm
    t.index ["staff_id"], name: "index_account_request_certifications_on_staff_id", using: :lsm
  end

  create_table "account_resumes", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.string "title"
    t.text "template"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.jsonb "account_information"
    t.index ["account_id"], name: "index_account_resumes_on_account_id", using: :lsm
  end

  create_table "account_settings", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.integer "allow_post_status", null: false
    t.integer "allow_view_status", null: false
    t.string "monitored_keywords", default: [], array: true
    t.integer "allow_tagging", null: false
    t.integer "allow_view_tagging", null: false
    t.boolean "review_tag_on_profile", default: false
    t.boolean "review_tag_on_feed", default: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "friend_list_visibility"
    t.boolean "allow_call_sound", default: true
    t.boolean "allow_chat_sound", default: true
    t.boolean "auto_open_chatbox", default: true
    t.integer "follower_visibility"
    t.integer "following_visibility"
    t.integer "who_can_follow_me", default: 0
    t.integer "public_post_comment", default: 0
    t.integer "public_post_notification", default: 0
    t.integer "public_profile_info", default: 0
    t.boolean "off_preview", default: true
    t.boolean "comment_ranking", default: false
    t.index ["account_id"], name: "index_account_settings_on_account_id", using: :lsm
  end

  create_table "account_socials", force: :cascade do |t|
    t.bigint "social_category_id"
    t.string "text"
    t.bigint "account_general_information_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_general_information_id"], name: "index_account_socials_on_account_general_information_id", using: :lsm
    t.index ["social_category_id"], name: "index_account_socials_on_social_category_id", using: :lsm
  end

  create_table "account_stats", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "statuses_count", default: 0, null: false
    t.bigint "following_count", default: 0, null: false
    t.bigint "followers_count", default: 0, null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.datetime "last_status_at", precision: nil
    t.bigint "friends_count", default: 0
    t.bigint "moments_count", default: 0
    t.datetime "last_distribution_at", default: -> { "(CURRENT_TIMESTAMP - 'PT5M'::interval)" }
    t.index ["account_id"], name: "index_account_stats_on_account_id", unique: true, using: :lsm
  end

  create_table "account_statuses_cleanup_policies", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.boolean "enabled", default: true, null: false
    t.integer "min_status_age", default: 1209600, null: false
    t.boolean "keep_direct", default: true, null: false
    t.boolean "keep_pinned", default: true, null: false
    t.boolean "keep_polls", default: false, null: false
    t.boolean "keep_media", default: false, null: false
    t.boolean "keep_self_fav", default: true, null: false
    t.boolean "keep_self_bookmark", default: true, null: false
    t.integer "min_favs"
    t.integer "min_reblogs"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_account_statuses_cleanup_policies_on_account_id", using: :lsm
  end

  create_table "account_warning_presets", force: :cascade do |t|
    t.text "text", default: "", null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.string "title", default: "", null: false
  end

  create_table "account_warnings", force: :cascade do |t|
    t.bigint "account_id"
    t.bigint "target_account_id"
    t.integer "action", default: 0, null: false
    t.text "text", default: "", null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["account_id"], name: "index_account_warnings_on_account_id", using: :lsm
    t.index ["target_account_id"], name: "index_account_warnings_on_target_account_id", using: :lsm
  end

  create_table "account_web_links", force: :cascade do |t|
    t.string "url", null: false
    t.bigint "account_general_information_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_general_information_id"], name: "index_account_web_links_on_account_general_information_id", using: :lsm
  end

  create_table "accounts", id: :bigint, default: -> { "timestamp_id('accounts'::text)" }, force: :cascade do |t|
    t.string "username", default: "", null: false
    t.string "domain"
    t.text "private_key"
    t.text "public_key", default: "", null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.text "note", default: "", null: false
    t.string "display_name", default: "", null: false
    t.string "uri", default: "", null: false
    t.string "url"
    t.string "avatar_file_name"
    t.string "avatar_content_type"
    t.integer "avatar_file_size"
    t.datetime "avatar_updated_at", precision: nil
    t.string "header_file_name"
    t.string "header_content_type"
    t.integer "header_file_size"
    t.datetime "header_updated_at", precision: nil
    t.string "avatar_remote_url"
    t.boolean "locked", default: false, null: false
    t.string "header_remote_url", default: "", null: false
    t.datetime "last_webfingered_at", precision: nil
    t.string "inbox_url", default: "", null: false
    t.string "outbox_url", default: "", null: false
    t.string "shared_inbox_url", default: "", null: false
    t.string "followers_url", default: "", null: false
    t.integer "protocol", default: 0, null: false
    t.boolean "memorial", default: false, null: false
    t.bigint "moved_to_account_id"
    t.string "featured_collection_url"
    t.jsonb "fields"
    t.string "actor_type"
    t.boolean "discoverable"
    t.string "also_known_as", array: true
    t.datetime "silenced_at", precision: nil
    t.datetime "suspended_at", precision: nil
    t.integer "trust_level"
    t.boolean "hide_collections"
    t.integer "avatar_storage_schema_version"
    t.integer "header_storage_schema_version"
    t.string "devices_url"
    t.integer "suspension_origin"
    t.datetime "sensitized_at", precision: nil
    t.boolean "is_flagged_as_spam", default: false, null: false
    t.bigint "banner_id"
    t.bigint "avatar_id"
    t.integer "theme", default: 0
    t.boolean "earn_money", default: false
    t.boolean "identity_verification", default: false
    t.integer "gender"
    t.boolean "certified", default: false
    t.boolean "first_update_profile", default: false
    t.datetime "update_display_name_at", precision: nil
    t.boolean "reset_password_required", default: false
    t.integer "count_report", default: 0
    t.bigint "complain_id"
    t.bigint "report_violation_id"
    t.jsonb "location"
    t.index "lower((username)::text) HASH, COALESCE(lower((domain)::text), ''::text) ASC", name: "index_accounts_on_username_and_domain_lower", unique: true, using: :lsm
    t.index ["avatar_id"], name: "index_accounts_on_avatar_id", using: :lsm
    t.index ["banner_id"], name: "index_accounts_on_banner_id", using: :lsm
    t.index ["complain_id"], name: "index_accounts_on_complain_id", using: :lsm
    t.index ["moved_to_account_id"], name: "index_accounts_on_moved_to_account_id", using: :lsm
    t.index ["report_violation_id"], name: "index_accounts_on_report_violation_id", using: :lsm
    t.index ["uri"], name: "index_accounts_on_uri", using: :lsm
    t.index ["url"], name: "index_accounts_on_url", using: :lsm
  end

  create_table "accounts_tags", id: false, force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "tag_id", null: false
    t.index ["account_id", "tag_id"], name: "index_accounts_tags_on_account_id_and_tag_id", using: :lsm
    t.index ["tag_id", "account_id"], name: "index_accounts_tags_on_tag_id_and_account_id", unique: true, using: :lsm
  end

  create_table "admin_action_logs", force: :cascade do |t|
    t.bigint "account_id"
    t.string "action", default: "", null: false
    t.string "target_type"
    t.bigint "target_id"
    t.text "recorded_changes", default: "", null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["account_id"], name: "index_admin_action_logs_on_account_id", using: :lsm
    t.index ["target_type", "target_id"], name: "index_admin_action_logs_on_target_type_and_target_id", using: :lsm
  end

  create_table "admin_menus", force: :cascade do |t|
    t.string "name"
    t.string "code"
  end

  create_table "albums", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.string "title", null: false
    t.integer "category"
    t.integer "media_count"
    t.string "description"
    t.integer "visibility", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "page_id"
    t.bigint "group_id"
    t.integer "statuses_count"
    t.index ["group_id"], name: "index_albums_on_group_id", using: :lsm
    t.index ["page_id"], name: "index_albums_on_page_id", using: :lsm
  end

  create_table "allow_notification_posts", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "allow", default: true
    t.bigint "status_id"
    t.bigint "account_id"
    t.index ["status_id", "account_id"], name: "index_allow_notification_posts_on_status_id_and_account_id", using: :lsm
  end

  create_table "announcement_mutes", force: :cascade do |t|
    t.bigint "account_id"
    t.bigint "announcement_id"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["account_id", "announcement_id"], name: "index_announcement_mutes_on_account_id_and_announcement_id", unique: true, using: :lsm
    t.index ["announcement_id"], name: "index_announcement_mutes_on_announcement_id", using: :lsm
  end

  create_table "announcement_reactions", force: :cascade do |t|
    t.bigint "account_id"
    t.bigint "announcement_id"
    t.string "name", default: "", null: false
    t.bigint "custom_emoji_id"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["account_id", "announcement_id", "name"], name: "index_announcement_reactions_on_account_id_and_announcement_id", unique: true, using: :lsm
    t.index ["announcement_id"], name: "index_announcement_reactions_on_announcement_id", using: :lsm
    t.index ["custom_emoji_id"], name: "index_announcement_reactions_on_custom_emoji_id", using: :lsm
  end

  create_table "announcements", force: :cascade do |t|
    t.text "text", default: "", null: false
    t.boolean "published", default: false, null: false
    t.boolean "all_day", default: false, null: false
    t.datetime "scheduled_at", precision: nil
    t.datetime "starts_at", precision: nil
    t.datetime "ends_at", precision: nil
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.datetime "published_at", precision: nil
    t.bigint "status_ids", array: true
  end

  create_table "backers", force: :cascade do |t|
    t.bigint "project_id"
    t.bigint "account_id"
    t.float "donate_value", default: 0.0
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "detail_type"
    t.index ["project_id"], name: "index_backers_on_project_id", using: :lsm
  end

  create_table "backups", force: :cascade do |t|
    t.bigint "user_id"
    t.string "dump_file_name"
    t.string "dump_content_type"
    t.datetime "dump_updated_at", precision: nil
    t.boolean "processed", default: false, null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.bigint "dump_file_size"
  end

  create_table "bank_accounts", force: :cascade do |t|
    t.bigint "account_id"
    t.string "title", null: false
    t.string "identity_verification_number", null: false
    t.bigint "bank_id", null: false
    t.string "bank_type", null: false
    t.bigint "bank_branch_id", null: false
    t.string "bank_account_number", null: false
    t.string "full_name_in_bank", null: false
    t.boolean "default"
    t.string "status"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_bank_accounts_on_account_id", using: :lsm
  end

  create_table "bank_branches", force: :cascade do |t|
    t.bigint "bank_id"
    t.integer "reference_id"
    t.integer "bank_region_id"
    t.string "branch_name", null: false
    t.string "code", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["bank_id"], name: "index_bank_branches_on_bank_id", using: :lsm
  end

  create_table "banks", force: :cascade do |t|
    t.string "bank_name", null: false
    t.integer "valid_lengths", default: [], array: true
    t.bigint "reference_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "block_invitation_events", force: :cascade do |t|
    t.bigint "target_account_id", null: false
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_block_invitation_events_on_account_id", using: :lsm
  end

  create_table "block_messages", force: :cascade do |t|
    t.bigint "target_account_id", null: false
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "target_account_id"], name: "index_block_messages_on_account_id_and_target_account_id", unique: true, using: :lsm
    t.index ["account_id"], name: "index_block_messages_on_account_id", using: :lsm
  end

  create_table "block_pages", force: :cascade do |t|
    t.bigint "page_id", null: false
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "page_id"], name: "index_block_pages_on_account_id_and_page_id", unique: true, using: :lsm
    t.index ["account_id"], name: "index_block_pages_on_account_id", using: :lsm
    t.index ["page_id"], name: "index_block_pages_on_page_id", using: :lsm
  end

  create_table "blocks", force: :cascade do |t|
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.bigint "account_id", null: false
    t.bigint "target_account_id", null: false
    t.string "uri"
    t.index ["account_id", "target_account_id"], name: "index_blocks_on_account_id_and_target_account_id", unique: true, using: :lsm
    t.index ["target_account_id"], name: "index_blocks_on_target_account_id", using: :lsm
  end

  create_table "bookmark_collections", force: :cascade do |t|
    t.bigint "account_id"
    t.string "name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_bookmark_collections_on_account_id", using: :lsm
    t.index ["name", "account_id"], name: "index_bookmark_collections_on_name_and_account_id", unique: true, using: :lsm
  end

  create_table "bookmarks", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.bigint "entity_id"
    t.string "entity_type"
    t.bigint "bookmark_collection_id"
  end

  create_table "brands", force: :cascade do |t|
    t.string "name", null: false
    t.string "icon"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "reference_id"
  end

  create_table "bundle_deals", force: :cascade do |t|
    t.bigint "account_id"
    t.bigint "page_id"
    t.string "name", null: false
    t.datetime "start_time", precision: nil, null: false
    t.datetime "end_time", precision: nil, null: false
    t.string "bundle_deal_type", null: false
    t.integer "purchase_limit", null: false
    t.string "status", null: false
    t.string "tier_1", default: [], array: true
    t.string "tier_2", default: [], array: true
    t.string "tier_3", default: [], array: true
    t.bigint "product_ids", default: [], array: true
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_bundle_deals_on_account_id", using: :lsm
    t.index ["page_id"], name: "index_bundle_deals_on_page_id", using: :lsm
  end

  create_table "campaigns", force: :cascade do |t|
    t.bigint "account_id"
    t.string "title", null: false
    t.datetime "start_date", precision: nil, null: false
    t.datetime "due_date", precision: nil, null: false
    t.string "description"
    t.bigint "banner_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "status"
    t.float "position"
    t.string "campaign_type"
    t.bigint "page_id"
    t.string "campaign_category"
    t.bigint "banner_id_2"
    t.bigint "banner_id_3"
    t.index ["account_id"], name: "index_campaigns_on_account_id", using: :lsm
    t.index ["page_id"], name: "index_campaigns_on_page_id", using: :lsm
  end

  create_table "cancel_reasons", force: :cascade do |t|
    t.string "text", null: false
    t.string "cancel_type", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "canonical_email_blocks", force: :cascade do |t|
    t.string "canonical_email_hash", default: "", null: false
    t.bigint "reference_account_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["canonical_email_hash"], name: "index_canonical_email_blocks_on_canonical_email_hash", unique: true, using: :lsm
    t.index ["reference_account_id"], name: "index_canonical_email_blocks_on_reference_account_id", using: :lsm
  end

  create_table "cart_items", force: :cascade do |t|
    t.bigint "shopping_cart_id"
    t.bigint "product_variant_id"
    t.bigint "page_id"
    t.integer "quantity"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["page_id"], name: "index_cart_items_on_page_id", using: :lsm
    t.index ["product_variant_id"], name: "index_cart_items_on_product_variant_id", using: :lsm
    t.index ["shopping_cart_id"], name: "index_cart_items_on_shopping_cart_id", using: :lsm
  end

  create_table "categories", force: :cascade do |t|
    t.string "text", null: false
    t.string "code"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "icon"
    t.string "category_type"
  end

  create_table "category_attributes", force: :cascade do |t|
    t.bigint "product_category_id", null: false
    t.bigint "product_attribute_id", null: false
    t.float "position", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["product_attribute_id"], name: "index_category_attributes_on_product_attribute_id", using: :lsm
    t.index ["product_category_id"], name: "index_category_attributes_on_product_category_id", using: :lsm
  end

  create_table "category_brands", force: :cascade do |t|
    t.bigint "product_category_id", null: false
    t.bigint "brand_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["brand_id"], name: "index_category_brands_on_brand_id", using: :lsm
    t.index ["product_category_id"], name: "index_category_brands_on_product_category_id", using: :lsm
  end

  create_table "comment_attachments", id: :bigint, default: -> { "timestamp_id('comment_attachments'::text)" }, force: :cascade do |t|
    t.bigint "comment_id"
    t.string "file_file_name"
    t.string "file_content_type"
    t.bigint "file_file_size"
    t.datetime "file_updated_at"
    t.string "remote_url"
    t.bigint "account_id", null: false
    t.integer "type", default: 0
    t.json "file_meta"
    t.text "description"
    t.string "blurhash"
    t.integer "processing"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "file_storage_schema_version"
    t.string "thumbnail_file_name"
    t.string "thumbnail_content_type"
    t.bigint "thumbnail_file_size"
    t.datetime "thumbnail_updated_at"
    t.string "thumbnail_remote_url"
    t.string "shortcode"
    t.string "video_id"
    t.boolean "attachment_linked"
    t.string "low_quality_video"
    t.index ["account_id"], name: "index_comment_attachments_on_account_id", using: :lsm
    t.index ["comment_id"], name: "index_comment_attachments_on_comment_id", using: :lsm
  end

  create_table "comment_favourites", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "favourite_id"
    t.bigint "comment_id"
    t.bigint "page_id"
    t.string "custom_vote_type"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_comment_favourites_on_account_id", using: :lsm
    t.index ["comment_id"], name: "index_comment_favourites_on_comment_id", using: :lsm
    t.index ["favourite_id"], name: "index_comment_favourites_on_favourite_id", using: :lsm
    t.index ["page_id"], name: "index_comment_favourites_on_page_id", using: :lsm
  end

  create_table "comment_stats", force: :cascade do |t|
    t.bigint "comment_id", null: false
    t.bigint "replies_count", default: 0
    t.bigint "favourites_count", default: 0
    t.bigint "custom_likes_count", default: 0
    t.bigint "custom_hahas_count", default: 0
    t.bigint "custom_angrys_count", default: 0
    t.bigint "custom_loves_count", default: 0
    t.bigint "custom_sads_count", default: 0
    t.bigint "custom_wows_count", default: 0
    t.bigint "custom_yays_count", default: 0
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "commenters_count", default: 0
    t.index ["comment_id"], name: "index_comment_stats_on_comment_id", using: :lsm
  end

  create_table "comment_tags", force: :cascade do |t|
    t.bigint "comment_id", null: false
    t.bigint "account_id", null: false
    t.bigint "entity_id"
    t.string "entity_type"
    t.string "mentions_status", default: "pending"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_comment_tags_on_account_id", using: :lsm
    t.index ["comment_id"], name: "index_comment_tags_on_comment_id", using: :lsm
  end

  create_table "comments", id: :bigint, default: -> { "timestamp_id('comments'::text)" }, force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "status_id", null: false
    t.bigint "page_owner_id"
    t.bigint "comment_id"
    t.text "text"
    t.boolean "sensitive", default: false
    t.boolean "rate_limit", default: false
    t.bigint "in_reply_to_id"
    t.jsonb "extra_body"
    t.datetime "revised_at"
    t.datetime "deleted_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "processing", default: 0
    t.bigint "post_category_id"
    t.index ["account_id"], name: "index_comments_on_account_id", using: :lsm
    t.index ["comment_id"], name: "index_comments_on_comment_id", using: :lsm
    t.index ["in_reply_to_id"], name: "index_comments_on_in_reply_to_id", using: :lsm
    t.index ["page_owner_id"], name: "index_comments_on_page_owner_id", using: :lsm
    t.index ["status_id"], name: "index_comments_on_status_id", using: :lsm
  end

  create_table "complain_attachments", force: :cascade do |t|
    t.bigint "complain_id"
    t.bigint "media_attachment_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["complain_id"], name: "index_complain_attachments_on_complain_id", using: :lsm
    t.index ["media_attachment_id"], name: "index_complain_attachments_on_media_attachment_id", using: :lsm
  end

  create_table "complains", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.string "entity_type", null: false
    t.bigint "entity_id", null: false
    t.integer "status"
    t.bigint "account_approve_id"
    t.text "note"
    t.text "note_admin"
    t.bigint "report_violation_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["report_violation_id"], name: "index_complains_on_report_violation_id", using: :lsm
  end

  create_table "config_ecoins", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.integer "ecoin", null: false
    t.integer "vnd", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_config_ecoins_on_account_id", using: :lsm
  end

  create_table "conversation_mutes", force: :cascade do |t|
    t.bigint "conversation_id", null: false
    t.bigint "account_id", null: false
    t.index ["account_id", "conversation_id"], name: "index_conversation_mutes_on_account_id_and_conversation_id", unique: true, using: :lsm
  end

  create_table "conversations", force: :cascade do |t|
    t.string "uri"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["uri"], name: "index_conversations_on_uri", unique: true, using: :lsm
  end

  create_table "course_categories", force: :cascade do |t|
    t.string "text"
    t.bigint "parent_category_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["parent_category_id"], name: "index_course_categories_on_parent_category_id", using: :lsm
  end

  create_table "course_chapters", force: :cascade do |t|
    t.bigint "course_id"
    t.string "title", null: false
    t.float "ordinal_number"
    t.integer "lesson_count", default: 0
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["course_id"], name: "index_course_chapters_on_course_id", using: :lsm
  end

  create_table "course_faqs", force: :cascade do |t|
    t.bigint "course_id"
    t.string "question"
    t.string "answer"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["course_id"], name: "index_course_faqs_on_course_id", using: :lsm
  end

  create_table "course_followers", force: :cascade do |t|
    t.bigint "course_id"
    t.bigint "account_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["course_id"], name: "index_course_followers_on_course_id", using: :lsm
  end

  create_table "course_hosts", force: :cascade do |t|
    t.bigint "course_id", null: false
    t.bigint "account_id", null: false
    t.bigint "page_owner_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_course_hosts_on_account_id", using: :lsm
    t.index ["course_id"], name: "index_course_hosts_on_course_id", using: :lsm
  end

  create_table "course_invitation_hosts", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "course_id", null: false
    t.bigint "target_account_id", null: false
    t.string "status"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_course_invitation_hosts_on_account_id", using: :lsm
    t.index ["course_id"], name: "index_course_invitation_hosts_on_course_id", using: :lsm
  end

  create_table "course_invitations", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "course_id", null: false
    t.bigint "target_account_id", null: false
    t.string "status"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_course_invitations_on_account_id", using: :lsm
    t.index ["course_id"], name: "index_course_invitations_on_course_id", using: :lsm
  end

  create_table "course_lesson_attachments", force: :cascade do |t|
    t.bigint "course_lesson_id"
    t.bigint "attachment_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["course_lesson_id"], name: "index_course_lesson_attachments_on_course_lesson_id", using: :lsm
  end

  create_table "course_lessons", force: :cascade do |t|
    t.bigint "course_chapter_id"
    t.string "title", null: false
    t.float "ordinal_number"
    t.integer "lesson_attachments_count", default: 0
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "description_lesson"
    t.index ["course_chapter_id"], name: "index_course_lessons_on_course_chapter_id", using: :lsm
  end

  create_table "course_participants", force: :cascade do |t|
    t.bigint "account_id"
    t.bigint "course_id"
    t.float "price", default: 0.0
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["account_id"], name: "index_course_participants_on_account_id", using: :lsm
    t.index ["course_id"], name: "index_course_participants_on_course_id", using: :lsm
  end

  create_table "course_ratings", force: :cascade do |t|
    t.bigint "course_id"
    t.bigint "account_id"
    t.bigint "comment_id"
    t.integer "rating"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_course_ratings_on_account_id", using: :lsm
    t.index ["course_id"], name: "index_course_ratings_on_course_id", using: :lsm
  end

  create_table "courses", force: :cascade do |t|
    t.bigint "account_id"
    t.string "title", null: false
    t.bigint "course_category_id", null: false
    t.float "price", null: false
    t.boolean "free", null: false
    t.string "target_audience"
    t.string "description_course"
    t.string "description_company"
    t.string "benefits"
    t.integer "followers_count", default: 0
    t.integer "participants_count", default: 0
    t.float "rating", default: 0.0
    t.string "status"
    t.string "note"
    t.integer "visibility", default: 0, null: false
    t.string "address"
    t.string "refund_policy"
    t.string "phone_number"
    t.bigint "page_owner_id"
    t.bigint "banner_id"
    t.bigint "introduction_video_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "allow_discussion", default: true
    t.integer "age_restrictions", default: 0
    t.integer "rating_count", default: 0
    t.integer "rating_sum", default: 0
    t.bigint "moderator_id"
    t.bigint "shares_count", default: 0
    t.integer "video_counts", default: 0
    t.bigint "from_account_id"
    t.jsonb "location"
    t.index ["account_id"], name: "index_courses_on_account_id", using: :lsm
    t.index ["from_account_id"], name: "index_courses_on_from_account_id", using: :lsm
    t.index ["moderator_id"], name: "index_courses_on_moderator_id", using: :lsm
  end

  create_table "custom_emoji_categories", force: :cascade do |t|
    t.string "name"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["name"], name: "index_custom_emoji_categories_on_name", unique: true, using: :lsm
  end

  create_table "custom_emojis", force: :cascade do |t|
    t.string "shortcode", default: "", null: false
    t.string "domain"
    t.string "image_file_name"
    t.string "image_content_type"
    t.integer "image_file_size"
    t.datetime "image_updated_at", precision: nil
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.boolean "disabled", default: false, null: false
    t.string "uri"
    t.string "image_remote_url"
    t.boolean "visible_in_picker", default: true, null: false
    t.bigint "category_id"
    t.integer "image_storage_schema_version"
    t.index ["shortcode", "domain"], name: "index_custom_emojis_on_shortcode_and_domain", unique: true, using: :lsm
  end

  create_table "custom_filters", force: :cascade do |t|
    t.bigint "account_id"
    t.datetime "expires_at", precision: nil
    t.text "phrase", default: "", null: false
    t.string "context", default: [], null: false, array: true
    t.boolean "irreversible", default: false, null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.boolean "whole_word", default: true, null: false
    t.index ["account_id"], name: "index_custom_filters_on_account_id", using: :lsm
  end

  create_table "customer_cares", force: :cascade do |t|
    t.text "describe"
    t.bigint "page_id", null: false
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_customer_cares_on_account_id", using: :lsm
    t.index ["page_id"], name: "index_customer_cares_on_page_id", using: :lsm
  end

  create_table "delivery_addresses", force: :cascade do |t|
    t.bigint "account_id"
    t.string "name", null: false
    t.string "phone_number", null: false
    t.string "addresses"
    t.string "detail_addresses"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "address_type"
    t.boolean "address_default"
    t.bigint "province_id"
    t.bigint "district_id"
    t.bigint "ward_id"
    t.jsonb "location"
    t.index ["account_id"], name: "index_delivery_addresses_on_account_id", using: :lsm
    t.index ["district_id"], name: "index_delivery_addresses_on_district_id", using: :lsm
    t.index ["province_id"], name: "index_delivery_addresses_on_province_id", using: :lsm
    t.index ["ward_id"], name: "index_delivery_addresses_on_ward_id", using: :lsm
  end

  create_table "device_tokens", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.string "device_id"
    t.string "device_token"
    t.string "platform"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "device_id"], name: "index_device_tokens_on_account_id_and_device_id", unique: true, using: :lsm
    t.index ["account_id"], name: "index_device_tokens_on_account_id", using: :lsm
  end

  create_table "devices", force: :cascade do |t|
    t.bigint "access_token_id"
    t.bigint "account_id"
    t.string "device_id", default: "", null: false
    t.string "name", default: "", null: false
    t.text "fingerprint_key", default: "", null: false
    t.text "identity_key", default: "", null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["access_token_id"], name: "index_devices_on_access_token_id", using: :lsm
    t.index ["account_id"], name: "index_devices_on_account_id", using: :lsm
  end

  create_table "distributions", force: :cascade do |t|
    t.bigint "entity_id", null: false
    t.string "entity_type", null: false
    t.bigint "account_id", null: false
    t.bigint "score"
    t.string "key"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "source_id"
    t.string "source_type"
    t.index ["account_id"], name: "index_distributions_on_account_id", using: :lsm
    t.index ["entity_id", "account_id", "entity_type", "key"], name: "index_distributes_on_entity_id_and_account_id_and_key", unique: true, using: :lsm
  end

  create_table "districts", force: :cascade do |t|
    t.integer "district_id", null: false
    t.integer "province_id", null: false
    t.string "district_name", null: false
    t.integer "code"
    t.integer "data_type"
    t.string "name_extension", default: [], array: true
    t.integer "is_enable"
    t.integer "support_type"
    t.boolean "can_update_cod"
    t.integer "status"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "domain_allows", force: :cascade do |t|
    t.string "domain", default: "", null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["domain"], name: "index_domain_allows_on_domain", unique: true, using: :lsm
  end

  create_table "domain_blocks", force: :cascade do |t|
    t.string "domain", default: "", null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.integer "severity", default: 0
    t.boolean "reject_media", default: false, null: false
    t.boolean "reject_reports", default: false, null: false
    t.text "private_comment"
    t.text "public_comment"
    t.boolean "obfuscate", default: false, null: false
    t.index ["domain"], name: "index_domain_blocks_on_domain", unique: true, using: :lsm
  end

  create_table "earn_moneys", force: :cascade do |t|
    t.bigint "account_id"
    t.bigint "entity_id", null: false
    t.string "entity_type", null: false
    t.string "status", null: false
    t.string "note"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "from_account_id"
    t.bigint "account_approve_id"
    t.index ["account_approve_id"], name: "index_earn_moneys_on_account_approve_id", using: :lsm
    t.index ["account_id"], name: "index_earn_moneys_on_account_id", using: :lsm
    t.index ["from_account_id"], name: "index_earn_moneys_on_from_account_id", using: :lsm
  end

  create_table "email_domain_blocks", force: :cascade do |t|
    t.string "domain", default: "", null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.bigint "parent_id"
    t.index ["domain"], name: "index_email_domain_blocks_on_domain", unique: true, using: :lsm
  end

  create_table "encrypted_messages", id: :bigint, default: -> { "timestamp_id('encrypted_messages'::text)" }, force: :cascade do |t|
    t.bigint "device_id"
    t.bigint "from_account_id"
    t.string "from_device_id", default: "", null: false
    t.integer "type", default: 0, null: false
    t.text "body", default: "", null: false
    t.text "digest", default: "", null: false
    t.text "message_franking", default: "", null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["device_id"], name: "index_encrypted_messages_on_device_id", using: :lsm
    t.index ["from_account_id"], name: "index_encrypted_messages_on_from_account_id", using: :lsm
  end

  create_table "event_accounts", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "event_id", null: false
    t.string "status", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "added_by_id"
    t.index ["account_id"], name: "index_event_accounts_on_account_id", using: :lsm
    t.index ["added_by_id"], name: "index_event_accounts_on_added_by_id", using: :lsm
    t.index ["event_id"], name: "index_event_accounts_on_event_id", using: :lsm
  end

  create_table "event_categories", force: :cascade do |t|
    t.string "text", null: false
    t.string "code"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "event_groups", force: :cascade do |t|
    t.bigint "event_id", null: false
    t.bigint "group_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["event_id"], name: "index_event_groups_on_event_id", using: :lsm
    t.index ["group_id"], name: "index_event_groups_on_group_id", using: :lsm
  end

  create_table "event_hosts", force: :cascade do |t|
    t.bigint "event_id", null: false
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "page_owner_id"
    t.index ["account_id"], name: "index_event_hosts_on_account_id", using: :lsm
    t.index ["event_id"], name: "index_event_hosts_on_event_id", using: :lsm
    t.index ["page_owner_id"], name: "index_event_hosts_on_page_owner_id", using: :lsm
  end

  create_table "event_invitation_hosts", force: :cascade do |t|
    t.bigint "event_id", null: false
    t.bigint "account_id"
    t.bigint "target_account_id", null: false
    t.string "status"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "page_owner_id"
    t.index ["account_id"], name: "index_event_invitation_hosts_on_account_id", using: :lsm
    t.index ["event_id"], name: "index_event_invitation_hosts_on_event_id", using: :lsm
    t.index ["page_owner_id"], name: "index_event_invitation_hosts_on_page_owner_id", using: :lsm
  end

  create_table "event_invitations", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "event_id", null: false
    t.bigint "target_account_id", null: false
    t.string "status"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_event_invitations_on_account_id", using: :lsm
    t.index ["event_id"], name: "index_event_invitations_on_event_id", using: :lsm
  end

  create_table "event_pages", force: :cascade do |t|
    t.bigint "event_id", null: false
    t.bigint "page_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["event_id"], name: "index_event_pages_on_event_id", using: :lsm
    t.index ["page_id"], name: "index_event_pages_on_page_id", using: :lsm
  end

  create_table "events", id: :bigint, default: -> { "timestamp_id('events'::text)" }, force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "page_id"
    t.bigint "group_id"
    t.bigint "event_category_id"
    t.bigint "category_id"
    t.bigint "banner_id"
    t.string "title", null: false
    t.text "description", null: false
    t.string "event_type", null: false
    t.integer "visibility", default: 0, null: false
    t.integer "users_interested_count", default: 0
    t.integer "users_going_count", default: 0
    t.integer "users_maybe_count", default: 0
    t.datetime "start_time", precision: nil
    t.datetime "end_time", precision: nil
    t.text "requirement"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.text "address"
    t.integer "statuses_count", default: 0
    t.bigint "page_owner_id"
    t.integer "shared_event_to_group_count", default: 0
    t.bigint "shares_count", default: 0
    t.datetime "deleted_at", precision: nil
    t.string "status", default: "active"
    t.bigint "complain_id"
    t.bigint "report_violation_id"
    t.jsonb "location"
    t.index ["account_id"], name: "index_events_on_account_id", using: :lsm
    t.index ["category_id"], name: "index_events_on_category_id", using: :lsm
    t.index ["complain_id"], name: "index_events_on_complain_id", using: :lsm
    t.index ["event_category_id"], name: "index_events_on_event_category_id", using: :lsm
    t.index ["group_id"], name: "index_events_on_group_id", using: :lsm
    t.index ["page_id"], name: "index_events_on_page_id", using: :lsm
    t.index ["page_owner_id"], name: "index_events_on_page_owner_id", using: :lsm
    t.index ["report_violation_id"], name: "index_events_on_report_violation_id", using: :lsm
  end

  create_table "family_members", force: :cascade do |t|
    t.bigint "account_id"
    t.bigint "partner_id"
    t.bigint "family_relationship_category_id"
    t.date "start_date"
    t.integer "visibility"
    t.integer "status"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "family_relationship_categories", force: :cascade do |t|
    t.string "code"
    t.string "name"
    t.string "reverse_relationship"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "faqs", force: :cascade do |t|
    t.bigint "project_id"
    t.string "question"
    t.string "answer"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["project_id"], name: "index_faqs_on_project_id", using: :lsm
  end

  create_table "favourites", force: :cascade do |t|
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.bigint "account_id", null: false
    t.bigint "status_id", null: false
    t.string "custom_vote_type"
    t.bigint "page_id"
    t.index ["account_id", "id"], name: "index_favourites_on_account_id_and_id", using: :lsm
    t.index ["account_id", "status_id", "page_id"], name: "index_favourites_on_account_id_and_status_id_and_page_id", unique: true, using: :lsm
    t.index ["page_id"], name: "index_favourites_on_page_id", using: :lsm
    t.index ["status_id"], name: "index_favourites_on_status_id", using: :lsm
  end

  create_table "featured_attachments", force: :cascade do |t|
    t.bigint "account_featured_content_id", null: false
    t.bigint "media_attachment_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_featured_content_id"], name: "index_featured_attachments_on_account_featured_content_id", using: :lsm
    t.index ["media_attachment_id"], name: "index_featured_attachments_on_media_attachment_id", using: :lsm
  end

  create_table "featured_tags", force: :cascade do |t|
    t.bigint "account_id"
    t.bigint "tag_id"
    t.bigint "statuses_count", default: 0, null: false
    t.datetime "last_status_at", precision: nil
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["account_id"], name: "index_featured_tags_on_account_id", using: :lsm
    t.index ["tag_id"], name: "index_featured_tags_on_tag_id", using: :lsm
  end

  create_table "feedback_categories", force: :cascade do |t|
    t.string "text", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "feedback_files", force: :cascade do |t|
    t.bigint "feedback_id", null: false
    t.bigint "media_attachment_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["feedback_id"], name: "index_feedback_files_on_feedback_id", using: :lsm
    t.index ["media_attachment_id"], name: "index_feedback_files_on_media_attachment_id", using: :lsm
  end

  create_table "feedbacks", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "feedback_category_id", null: false
    t.text "description"
    t.text "note"
    t.string "feedback_type"
    t.string "status"
    t.bigint "from_account_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "entity_id"
    t.index ["account_id"], name: "index_feedbacks_on_account_id", using: :lsm
    t.index ["feedback_category_id"], name: "index_feedbacks_on_feedback_category_id", using: :lsm
  end

  create_table "flash_sales", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "page_id", null: false
    t.bigint "campaign_id", null: false
    t.bigint "product_ids", default: [], array: true
    t.string "status"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "active", default: true
    t.index ["account_id"], name: "index_flash_sales_on_account_id", using: :lsm
    t.index ["campaign_id"], name: "index_flash_sales_on_campaign_id", using: :lsm
    t.index ["page_id"], name: "index_flash_sales_on_page_id", using: :lsm
  end

  create_table "follow_recommendation_suppressions", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_follow_recommendation_suppressions_on_account_id", unique: true, using: :lsm
  end

  create_table "follow_requests", force: :cascade do |t|
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.bigint "account_id", null: false
    t.bigint "target_account_id", null: false
    t.boolean "show_reblogs", default: true, null: false
    t.string "uri"
    t.boolean "notify", default: false, null: false
    t.index ["account_id", "target_account_id"], name: "index_follow_requests_on_account_id_and_target_account_id", unique: true, using: :lsm
  end

  create_table "follows", force: :cascade do |t|
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.bigint "account_id", null: false
    t.bigint "target_account_id", null: false
    t.boolean "show_reblogs", default: true, null: false
    t.string "uri"
    t.boolean "notify", default: false, null: false
    t.index ["account_id", "target_account_id"], name: "index_follows_on_account_id_and_target_account_id", unique: true, using: :lsm
    t.index ["target_account_id"], name: "index_follows_on_target_account_id", using: :lsm
  end

  create_table "frames", force: :cascade do |t|
    t.string "name", null: false
    t.string "url"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "friendship_requests", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "target_account_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "status"
  end

  create_table "friendships", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "target_account_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "group_accounts", force: :cascade do |t|
    t.bigint "group_id", null: false
    t.bigint "account_id", null: false
    t.boolean "write_permissions", default: false, null: false
    t.string "role"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "requires_post_approval", default: true
    t.bigint "added_by_id"
    t.boolean "follow", default: true
    t.index ["account_id"], name: "index_group_accounts_on_account_id", using: :lsm
    t.index ["added_by_id"], name: "index_group_accounts_on_added_by_id", using: :lsm
    t.index ["group_id"], name: "index_group_accounts_on_group_id", using: :lsm
  end

  create_table "group_activity_logs", force: :cascade do |t|
    t.bigint "group_id", null: false
    t.bigint "account_id", null: false
    t.bigint "partner_id"
    t.string "entity_type"
    t.bigint "entity_id"
    t.string "activity_type"
    t.text "description"
    t.text "note"
    t.jsonb "payload"
    t.string "url"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "group_invitations", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "target_account_id", null: false
    t.bigint "group_id", null: false
    t.string "role"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "status"
  end

  create_table "group_join_requests", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "group_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "status"
    t.index ["account_id"], name: "index_group_join_requests_on_account_id", using: :lsm
    t.index ["group_id"], name: "index_group_join_requests_on_group_id", using: :lsm
  end

  create_table "group_member_answers", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "question_id", null: false
    t.text "answer", default: [], array: true
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "group_member_questions", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "group_id", null: false
    t.text "question_text"
    t.integer "question_type"
    t.string "options", default: [], null: false, array: true
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_group_member_questions_on_account_id", using: :lsm
    t.index ["group_id"], name: "index_group_member_questions_on_group_id", using: :lsm
  end

  create_table "group_removed_accounts", force: :cascade do |t|
    t.bigint "group_id", null: false
    t.bigint "account_id", null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["account_id", "group_id"], name: "index_group_removed_accounts_on_account_id_and_group_id", unique: true, using: :lsm
    t.index ["account_id"], name: "index_group_removed_accounts_on_account_id", using: :lsm
    t.index ["group_id", "account_id"], name: "index_group_removed_accounts_on_group_id_and_account_id", using: :lsm
    t.index ["group_id"], name: "index_group_removed_accounts_on_group_id", using: :lsm
  end

  create_table "group_reported_statuses", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "group_id", null: false
    t.bigint "status_id", null: false
    t.integer "category"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_group_reported_statuses_on_account_id", using: :lsm
    t.index ["group_id"], name: "index_group_reported_statuses_on_group_id", using: :lsm
    t.index ["status_id"], name: "index_group_reported_statuses_on_status_id", using: :lsm
  end

  create_table "group_rules", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "group_id", null: false
    t.string "title"
    t.text "description"
    t.float "position"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_group_rules_on_account_id", using: :lsm
    t.index ["group_id"], name: "index_group_rules_on_group_id", using: :lsm
  end

  create_table "group_status_alerts", force: :cascade do |t|
    t.bigint "status_id", null: false
    t.bigint "group_id", null: false
    t.string "keywords", null: false, array: true
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "deleted_at", precision: nil
    t.bigint "comment_id"
    t.index ["group_id"], name: "index_group_status_alerts_on_group_id", using: :lsm
    t.index ["status_id"], name: "index_group_status_alerts_on_status_id", using: :lsm
  end

  create_table "group_types", force: :cascade do |t|
    t.string "name", default: "", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "description"
    t.string "icon"
  end

  create_table "groups", id: :bigint, default: -> { "timestamp_id('groups'::text)" }, force: :cascade do |t|
    t.bigint "account_id"
    t.bigint "group_type_id"
    t.string "title", null: false
    t.string "description"
    t.integer "member_count", default: 0
    t.integer "request_member_count", default: 0
    t.string "slug"
    t.string "tags", default: [], array: true
    t.string "string", default: [], array: true
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "is_private", default: false
    t.boolean "is_visible", default: true
    t.boolean "is_archived", default: false
    t.string "cover_image_file_name"
    t.string "cover_image_content_type"
    t.bigint "cover_image_file_size"
    t.datetime "cover_image_updated_at", precision: nil
    t.boolean "requires_post_approval", default: true
    t.integer "inactivate_reason"
    t.string "monitored_keywords", default: [], array: true
    t.bigint "banner_id"
    t.bigint "category_id"
    t.datetime "last_status_at", precision: nil, default: "2022-08-09 03:39:16"
    t.integer "statuses_count", default: 0
    t.string "username"
    t.string "post_permission_setting", default: "NONE"
    t.string "post_approval_setting", default: "NONE"
    t.bigint "place_id"
    t.boolean "earn_money", default: false
    t.bigint "moments_count", default: 0
    t.integer "group_status_alerts_count", default: 0
    t.integer "group_reported_statuses_count", default: 0
    t.integer "approved_group_statuses_count", default: 0
    t.integer "group_pending_statuses_count", default: 0
    t.datetime "deleted_at", precision: nil
    t.string "status", default: "active"
    t.integer "count_report", default: 0
    t.bigint "report_violation_id"
    t.bigint "complain_id"
    t.index ["account_id"], name: "index_groups_on_account_id", using: :lsm
    t.index ["banner_id"], name: "index_groups_on_banner_id", using: :lsm
    t.index ["category_id"], name: "index_groups_on_category_id", using: :lsm
    t.index ["complain_id"], name: "index_groups_on_complain_id", using: :lsm
    t.index ["group_type_id"], name: "index_groups_on_group_type_id", using: :lsm
    t.index ["report_violation_id"], name: "index_groups_on_report_violation_id", using: :lsm
    t.index ["username"], name: "index_groups_on_username", unique: true, using: :lsm
  end

  create_table "history_stickers", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.text "link", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "identities", force: :cascade do |t|
    t.string "provider", default: "", null: false
    t.string "uid", default: "", null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.bigint "user_id"
    t.index ["user_id"], name: "index_identities_on_user_id", using: :lsm
  end

  create_table "identity_verifications", force: :cascade do |t|
    t.bigint "account_id"
    t.string "status", null: false
    t.string "note"
    t.bigint "identity_card_front_id"
    t.bigint "identity_card_back_id"
    t.bigint "identity_verification_video_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "from_account_id"
    t.string "name"
    t.string "phone_number"
    t.bigint "account_approve_id"
    t.index ["account_approve_id"], name: "index_identity_verifications_on_account_approve_id", using: :lsm
    t.index ["account_id"], name: "index_identity_verifications_on_account_id", using: :lsm
    t.index ["from_account_id"], name: "index_identity_verifications_on_from_account_id", using: :lsm
  end

  create_table "imports", force: :cascade do |t|
    t.integer "type", null: false
    t.boolean "approved", default: false, null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.string "data_file_name"
    t.string "data_content_type"
    t.integer "data_file_size"
    t.datetime "data_updated_at", precision: nil
    t.bigint "account_id", null: false
    t.boolean "overwrite", default: false, null: false
  end

  create_table "invites", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "code", default: "", null: false
    t.datetime "expires_at", precision: nil
    t.integer "max_uses"
    t.integer "uses", default: 0, null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.boolean "autofollow", default: false, null: false
    t.text "comment"
    t.index ["code"], name: "index_invites_on_code", unique: true, using: :lsm
    t.index ["user_id"], name: "index_invites_on_user_id", using: :lsm
  end

  create_table "ip_blocks", force: :cascade do |t|
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.datetime "expires_at", precision: nil
    t.inet "ip", default: "0.0.0.0", null: false
    t.integer "severity", default: 0, null: false
    t.text "comment", default: "", null: false
  end

  create_table "life_event_categories", force: :cascade do |t|
    t.string "code"
    t.string "name"
    t.bigint "parent_id"
    t.string "url"
    t.string "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "video_url"
    t.string "dark_mode_url"
    t.string "example"
    t.index ["parent_id"], name: "index_life_event_categories_on_parent_id", using: :lsm
  end

  create_table "life_events", force: :cascade do |t|
    t.string "name"
    t.bigint "account_id"
    t.bigint "partner_id"
    t.bigint "life_event_category_id"
    t.bigint "status_id"
    t.date "start_date"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "default_media_url"
    t.string "school_type"
    t.string "icon_url"
    t.bigint "place_id"
    t.bigint "page_id"
    t.string "company"
    t.string "position"
    t.string "city"
    t.string "description"
    t.boolean "currently"
    t.datetime "end_date", precision: nil
    t.integer "visibility"
    t.string "concentration1"
    t.string "concentration2"
    t.string "concentration3"
    t.string "attended_for"
    t.string "degree"
    t.boolean "graduate"
    t.index ["page_id"], name: "index_life_events_on_page_id", using: :lsm
  end

  create_table "list_accounts", force: :cascade do |t|
    t.bigint "list_id", null: false
    t.bigint "account_id", null: false
    t.bigint "follow_id"
    t.index ["account_id", "list_id"], name: "index_list_accounts_on_account_id_and_list_id", unique: true, using: :lsm
    t.index ["follow_id"], name: "index_list_accounts_on_follow_id", using: :lsm
    t.index ["list_id", "account_id"], name: "index_list_accounts_on_list_id_and_account_id", using: :lsm
  end

  create_table "lists", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.string "title", default: "", null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.integer "replies_policy", default: 0, null: false
    t.index ["account_id"], name: "index_lists_on_account_id", using: :lsm
  end

  create_table "login_activities", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "authentication_method"
    t.string "provider"
    t.boolean "success"
    t.string "failure_reason"
    t.inet "ip"
    t.string "user_agent"
    t.datetime "created_at", precision: nil
    t.index ["user_id"], name: "index_login_activities_on_user_id", using: :lsm
  end

  create_table "markers", force: :cascade do |t|
    t.bigint "user_id"
    t.string "timeline", default: "", null: false
    t.bigint "last_read_id", default: 0, null: false
    t.integer "lock_version", default: 0, null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["user_id", "timeline"], name: "index_markers_on_user_id_and_timeline", unique: true, using: :lsm
  end

  create_table "measurements", force: :cascade do |t|
    t.string "title", null: false
    t.string "measurement_type", null: false
    t.string "code"
    t.string "values", default: [], array: true
    t.bigint "size_chart_category_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "media_attachments", id: :bigint, default: -> { "timestamp_id('media_attachments'::text)" }, force: :cascade do |t|
    t.bigint "status_id"
    t.string "file_file_name"
    t.string "file_content_type"
    t.integer "file_file_size"
    t.datetime "file_updated_at", precision: nil
    t.string "remote_url", default: "", null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.string "shortcode"
    t.integer "type", default: 0, null: false
    t.json "file_meta"
    t.bigint "account_id"
    t.text "description"
    t.bigint "scheduled_status_id"
    t.string "blurhash"
    t.integer "processing"
    t.integer "file_storage_schema_version"
    t.string "thumbnail_file_name"
    t.string "thumbnail_content_type"
    t.integer "thumbnail_file_size"
    t.datetime "thumbnail_updated_at", precision: nil
    t.string "thumbnail_remote_url"
    t.bigint "status_media_id"
    t.bigint "album_id"
    t.bigint "frame_id"
    t.text "show_url"
    t.string "video_id"
    t.bigint "audio_id"
    t.float "position"
    t.boolean "attachment_linked", default: false
    t.string "overlay_file_name"
    t.string "overlay_content_type"
    t.bigint "overlay_file_size"
    t.datetime "overlay_updated_at", precision: nil
    t.bigint "sound_id"
    t.string "low_quality_video"
    t.string "owner_type"
    t.bigint "owner_id"
    t.integer "post_type"
    t.integer "visibility"
    t.bigint "post_category_id"
    t.index ["account_id", "status_id"], name: "index_media_attachments_on_account_id_and_status_id", order: { status_id: :desc }, using: :lsm
    t.index ["audio_id"], name: "index_media_attachments_on_audio_id", using: :lsm
    t.index ["frame_id"], name: "index_media_attachments_on_frame_id", using: :lsm
    t.index ["owner_type", "owner_id"], name: "index_media_attachments_on_owner_type_and_owner_id", using: :lsm
    t.index ["post_category_id"], name: "index_media_attachments_on_post_category_id", using: :lsm
    t.index ["post_type"], name: "index_media_attachments_on_post_type", using: :lsm
    t.index ["scheduled_status_id"], name: "index_media_attachments_on_scheduled_status_id", using: :lsm
    t.index ["shortcode"], name: "index_media_attachments_on_shortcode", unique: true, using: :lsm
    t.index ["sound_id"], name: "index_media_attachments_on_sound_id", using: :lsm
    t.index ["status_id"], name: "index_media_attachments_on_status_id", using: :lsm
    t.index ["status_media_id"], name: "index_media_attachments_on_status_media_id", using: :lsm
    t.index ["visibility"], name: "index_media_attachments_on_visibility", using: :lsm
  end

  create_table "mentions", force: :cascade do |t|
    t.bigint "status_id"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.bigint "account_id"
    t.boolean "silent", default: false, null: false
    t.string "mentions_status", default: "pending"
    t.index ["account_id", "status_id"], name: "index_mentions_on_account_id_and_status_id", unique: true, using: :lsm
    t.index ["status_id"], name: "index_mentions_on_status_id", using: :lsm
  end

  create_table "merchant_payment_requests", force: :cascade do |t|
    t.bigint "account_id"
    t.string "type_request"
    t.string "status"
    t.float "amount"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "description"
    t.index ["account_id"], name: "index_merchant_payment_requests_on_account_id", using: :lsm
  end

  create_table "music_authors", force: :cascade do |t|
    t.bigint "music_id", null: false
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_music_authors_on_account_id", using: :lsm
    t.index ["music_id"], name: "index_music_authors_on_music_id", using: :lsm
  end

  create_table "music_categories", force: :cascade do |t|
    t.string "text"
    t.string "avatar_url"
    t.string "banner_url"
    t.string "code"
    t.string "color"
    t.bigint "parent_category_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["parent_category_id"], name: "index_music_categories_on_parent_category_id", using: :lsm
  end

  create_table "music_histories", force: :cascade do |t|
    t.bigint "music_id", null: false
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_music_histories_on_account_id", using: :lsm
    t.index ["music_id"], name: "index_music_histories_on_music_id", using: :lsm
  end

  create_table "music_invitation_authors", force: :cascade do |t|
    t.bigint "music_id", null: false
    t.bigint "account_id", null: false
    t.bigint "target_account_id", null: false
    t.bigint "page_owner_id", null: false
    t.string "status", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_music_invitation_authors_on_account_id", using: :lsm
    t.index ["music_id"], name: "index_music_invitation_authors_on_music_id", using: :lsm
  end

  create_table "musics", force: :cascade do |t|
    t.string "name", null: false
    t.text "lyrics"
    t.bigint "media_id", null: false
    t.bigint "music_category_id"
    t.bigint "status_id"
    t.bigint "account_id", null: false
    t.bigint "page_owner_id", null: false
    t.bigint "views_count", default: 0
    t.string "status"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "banner_id"
    t.text "note"
    t.bigint "from_account_id"
    t.bigint "account_approve_id"
    t.text "description"
    t.datetime "approval_time", precision: nil
    t.bigint "copyright_id"
    t.bigint "complain_id"
    t.bigint "report_violation_id"
    t.index ["account_approve_id"], name: "index_musics_on_account_approve_id", using: :lsm
    t.index ["account_id"], name: "index_musics_on_account_id", using: :lsm
    t.index ["banner_id"], name: "index_musics_on_banner_id", using: :lsm
    t.index ["complain_id"], name: "index_musics_on_complain_id", using: :lsm
    t.index ["from_account_id"], name: "index_musics_on_from_account_id", using: :lsm
    t.index ["music_category_id"], name: "index_musics_on_music_category_id", using: :lsm
    t.index ["report_violation_id"], name: "index_musics_on_report_violation_id", using: :lsm
    t.index ["status_id"], name: "index_musics_on_status_id", using: :lsm
  end

  create_table "mutes", force: :cascade do |t|
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.boolean "hide_notifications", default: true, null: false
    t.bigint "account_id", null: false
    t.bigint "target_account_id", null: false
    t.datetime "expires_at", precision: nil
    t.index ["account_id", "target_account_id"], name: "index_mutes_on_account_id_and_target_account_id", unique: true, using: :lsm
    t.index ["target_account_id"], name: "index_mutes_on_target_account_id", using: :lsm
  end

  create_table "my_vouchers", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "voucher_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_my_vouchers_on_account_id", using: :lsm
    t.index ["voucher_id"], name: "index_my_vouchers_on_voucher_id", using: :lsm
  end

  create_table "notifications", force: :cascade do |t|
    t.bigint "activity_id", null: false
    t.string "activity_type", null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.bigint "account_id", null: false
    t.bigint "from_account_id", null: false
    t.string "type"
    t.boolean "read", default: false
    t.bigint "source_id"
    t.string "source_type"
    t.bigint "page_owner_id"
    t.jsonb "data_template"
    t.index ["account_id", "id", "type"], name: "index_notifications_on_account_id_and_id_and_type", order: { id: :desc }, using: :lsm
    t.index ["activity_id", "activity_type"], name: "index_notifications_on_activity_id_and_activity_type", using: :lsm
    t.index ["from_account_id"], name: "index_notifications_on_from_account_id", using: :lsm
    t.index ["page_owner_id"], name: "index_notifications_on_page_owner_id", using: :lsm
  end

  create_table "oauth_access_grants", force: :cascade do |t|
    t.string "token", null: false
    t.integer "expires_in", null: false
    t.text "redirect_uri", null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "revoked_at", precision: nil
    t.string "scopes"
    t.bigint "application_id", null: false
    t.bigint "resource_owner_id", null: false
    t.index ["resource_owner_id"], name: "index_oauth_access_grants_on_resource_owner_id", using: :lsm
    t.index ["token"], name: "index_oauth_access_grants_on_token", unique: true, using: :lsm
  end

  create_table "oauth_access_tokens", force: :cascade do |t|
    t.string "token", null: false
    t.string "refresh_token"
    t.integer "expires_in"
    t.datetime "revoked_at", precision: nil
    t.datetime "created_at", precision: nil, null: false
    t.string "scopes"
    t.bigint "application_id"
    t.bigint "resource_owner_id"
    t.index ["refresh_token"], name: "index_oauth_access_tokens_on_refresh_token", unique: true, using: :lsm
    t.index ["resource_owner_id"], name: "index_oauth_access_tokens_on_resource_owner_id", using: :lsm
    t.index ["token"], name: "index_oauth_access_tokens_on_token", unique: true, using: :lsm
  end

  create_table "oauth_applications", force: :cascade do |t|
    t.string "name", null: false
    t.string "uid", null: false
    t.string "secret", null: false
    t.text "redirect_uri", null: false
    t.string "scopes", default: "", null: false
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.boolean "superapp", default: false, null: false
    t.string "website"
    t.string "owner_type"
    t.bigint "owner_id"
    t.boolean "confidential", default: true, null: false
    t.index ["owner_id", "owner_type"], name: "index_oauth_applications_on_owner_id_and_owner_type", using: :lsm
    t.index ["uid"], name: "index_oauth_applications_on_uid", unique: true, using: :lsm
  end

  create_table "one_time_keys", force: :cascade do |t|
    t.bigint "device_id"
    t.string "key_id", default: "", null: false
    t.text "key", default: "", null: false
    t.text "signature", default: "", null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["device_id"], name: "index_one_time_keys_on_device_id", using: :lsm
    t.index ["key_id"], name: "index_one_time_keys_on_key_id", using: :lsm
  end

  create_table "order_items", force: :cascade do |t|
    t.bigint "order_id"
    t.bigint "product_variant_id"
    t.integer "quantity"
    t.float "price"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["order_id"], name: "index_order_items_on_order_id", using: :lsm
    t.index ["product_variant_id"], name: "index_order_items_on_product_variant_id", using: :lsm
  end

  create_table "orders", force: :cascade do |t|
    t.bigint "account_id"
    t.bigint "page_id"
    t.bigint "delivery_address_id"
    t.bigint "shipping_method_id"
    t.float "delivery_fee"
    t.float "subtotal"
    t.float "order_total"
    t.string "status"
    t.string "note"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "payment_status"
    t.bigint "cancel_reason_id"
    t.boolean "allow_rating", default: true
    t.datetime "payment_time", precision: nil
    t.datetime "shipping_time", precision: nil
    t.datetime "delivered_time", precision: nil
    t.datetime "finish_time", precision: nil
    t.datetime "cancelled_time", precision: nil
    t.string "seller_note"
    t.string "shipping_code"
    t.string "shop_voucher"
    t.string "emso_voucher"
    t.string "shipping_voucher"
    t.bigint "parent_order_id"
    t.index ["account_id"], name: "index_orders_on_account_id", using: :lsm
    t.index ["page_id"], name: "index_orders_on_page_id", using: :lsm
  end

  create_table "page_accounts", force: :cascade do |t|
    t.bigint "page_id", null: false
    t.bigint "account_id", null: false
    t.string "role"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "added_by_id"
    t.integer "score", default: 0
    t.index ["account_id"], name: "index_page_accounts_on_account_id", using: :lsm
    t.index ["added_by_id"], name: "index_page_accounts_on_added_by_id", using: :lsm
    t.index ["page_id"], name: "index_page_accounts_on_page_id", using: :lsm
  end

  create_table "page_blocks", force: :cascade do |t|
    t.bigint "page_id", null: false
    t.bigint "account_id", null: false
    t.bigint "target_account_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_page_blocks_on_account_id", using: :lsm
    t.index ["page_id"], name: "index_page_blocks_on_page_id", using: :lsm
  end

  create_table "page_blood_donations", force: :cascade do |t|
    t.bigint "account_id"
    t.bigint "page_id"
    t.string "status", null: false
    t.string "note"
    t.string "phone_number"
    t.string "email"
    t.bigint "from_account_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "account_approve_id"
    t.index ["account_approve_id"], name: "index_page_blood_donations_on_account_approve_id", using: :lsm
    t.index ["account_id"], name: "index_page_blood_donations_on_account_id", using: :lsm
    t.index ["page_id"], name: "index_page_blood_donations_on_page_id", using: :lsm
  end

  create_table "page_categories", force: :cascade do |t|
    t.string "text", default: "", null: false
    t.string "code", default: "", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "related_category", default: [], array: true
  end

  create_table "page_categories_pages", force: :cascade do |t|
    t.bigint "page_id", null: false
    t.bigint "page_category_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["page_category_id"], name: "index_page_categories_pages_on_page_category_id", using: :lsm
    t.index ["page_id"], name: "index_page_categories_pages_on_page_id", using: :lsm
  end

  create_table "page_feedbacks", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "page_id", null: false
    t.text "content"
    t.float "rating"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "page_follows", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "page_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "page_groups", force: :cascade do |t|
    t.bigint "page_id", null: false
    t.bigint "group_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "page_identity_verifications", force: :cascade do |t|
    t.bigint "account_id"
    t.bigint "page_id"
    t.string "status", null: false
    t.string "note"
    t.string "tax_code"
    t.string "company"
    t.bigint "business_registration_id"
    t.bigint "from_account_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "account_approve_id"
    t.index ["account_approve_id"], name: "index_page_identity_verifications_on_account_approve_id", using: :lsm
    t.index ["account_id"], name: "index_page_identity_verifications_on_account_id", using: :lsm
    t.index ["page_id"], name: "index_page_identity_verifications_on_page_id", using: :lsm
  end

  create_table "page_invitation_follows", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "page_id", null: false
    t.bigint "target_account_id", null: false
    t.string "status"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "invitation_type"
  end

  create_table "page_invitations", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "target_account_id", null: false
    t.bigint "page_id", null: false
    t.string "role"
    t.string "status"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "page_likes", force: :cascade do |t|
    t.bigint "page_id", null: false
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_page_likes_on_account_id", using: :lsm
    t.index ["page_id"], name: "index_page_likes_on_page_id", using: :lsm
  end

  create_table "page_management_histories", force: :cascade do |t|
    t.bigint "page_id", null: false
    t.bigint "account_id", null: false
    t.bigint "target_account_id"
    t.string "activity_type"
    t.text "description"
    t.jsonb "payload"
    t.string "url"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "page_setting_notifications", force: :cascade do |t|
    t.bigint "page_id", null: false
    t.boolean "global_notifications", default: true
    t.boolean "allow_notifications", default: true
    t.boolean "allow_sms_notifications", default: true
    t.boolean "allow_email_notifications", default: true
    t.boolean "new_message", default: true
    t.boolean "new_page_checkin", default: true
    t.boolean "new_page_mention", default: true
    t.boolean "new_page_review", default: true
    t.boolean "new_post_comment", default: true
    t.boolean "new_like", default: true
    t.boolean "new_like_on_page_post", default: true
    t.boolean "new_subscribers_to_event", default: true
    t.boolean "new_followers_of_page", default: true
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "page_settings", force: :cascade do |t|
    t.bigint "page_id", null: false
    t.integer "visitor_posts", default: 1
    t.integer "age_restrictions", default: 1
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "page_statistics", force: :cascade do |t|
    t.bigint "page_id", null: false
    t.string "time_range", null: false
    t.integer "time_identity", null: false
    t.integer "post_count"
    t.bigint "interaction_count"
    t.integer "new_follow_count"
    t.index ["page_id"], name: "index_page_statistics_on_page_id", using: :lsm
  end

  create_table "page_status_alerts", force: :cascade do |t|
    t.bigint "page_id", null: false
    t.bigint "status_id", null: false
    t.string "keywords", null: false, array: true
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "comment_id"
    t.index ["page_id"], name: "index_page_status_alerts_on_page_id", using: :lsm
    t.index ["status_id"], name: "index_page_status_alerts_on_status_id", using: :lsm
  end

  create_table "pages", force: :cascade do |t|
    t.bigint "account_id"
    t.bigint "banner_id"
    t.bigint "avatar_id"
    t.string "title", null: false
    t.text "description"
    t.integer "like_count", default: 0
    t.integer "follow_count", default: 0
    t.float "rating", default: 0.0
    t.integer "review_count", default: 0
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "email"
    t.string "phone_number"
    t.string "whatsapp_number"
    t.string "website"
    t.string "policy_link"
    t.text "impressum"
    t.text "products"
    t.text "addition_information"
    t.string "monitored_keywords", default: [], array: true
    t.boolean "is_published", default: true
    t.string "hours_type"
    t.jsonb "schedule"
    t.string "temporary_hours_status"
    t.jsonb "differently_open_offerings"
    t.string "button_key"
    t.jsonb "button_value"
    t.string "username"
    t.datetime "last_status_at", precision: nil, default: "2022-08-09 03:39:16"
    t.integer "statuses_count", default: 0
    t.string "zip"
    t.text "address"
    t.string "country_code"
    t.string "rank"
    t.string "total_score"
    t.string "state"
    t.string "city"
    t.string "street"
    t.string "avatar_url"
    t.string "place_id"
    t.bigint "avatar_attachment_id"
    t.boolean "earn_money", default: false
    t.bigint "province_id"
    t.integer "rating_product_count", default: 0
    t.boolean "is_place", default: false
    t.bigint "moments_count", default: 0
    t.bigint "district_id"
    t.bigint "ward_id"
    t.boolean "identity_verification", default: false
    t.boolean "certified", default: false
    t.integer "products_count", default: 0
    t.string "page_type"
    t.string "page_purpose"
    t.integer "page_status_alerts_count", default: 0
    t.integer "count_approval_products", default: 0
    t.datetime "approval_time", precision: nil
    t.integer "count_return_products", default: 0
    t.boolean "pending_identity", default: false
    t.string "relationship"
    t.bigint "employee_id"
    t.string "status", default: "active"
    t.datetime "request_at", precision: nil
    t.boolean "shop_mall", default: false
    t.integer "count_report", default: 0
    t.bigint "account_approve_id"
    t.string "job_worker_id"
    t.bigint "report_violation_id"
    t.datetime "last_distribution_at", default: -> { "(CURRENT_TIMESTAMP - 'PT5M'::interval)" }
    t.bigint "complain_id"
    t.jsonb "location"
    t.bigint "watches_count", default: 0
    t.integer "status_new", limit: 2
    t.index ["account_approve_id"], name: "index_pages_on_account_approve_id", using: :lsm
    t.index ["avatar_attachment_id"], name: "index_pages_on_avatar_attachment_id", using: :lsm
    t.index ["complain_id"], name: "index_pages_on_complain_id", using: :lsm
    t.index ["district_id"], name: "index_pages_on_district_id", using: :lsm
    t.index ["employee_id"], name: "index_pages_on_employee_id", using: :lsm
    t.index ["products_count"], name: "index_pages_on_products_count", using: :lsm
    t.index ["report_violation_id"], name: "index_pages_on_report_violation_id", using: :lsm
    t.index ["shop_mall"], name: "index_pages_on_shop_mall", using: :lsm
    t.index ["status"], name: "index_pages_on_status", using: :lsm
    t.index ["status_new"], name: "index_pages_on_status_new", using: :lsm
    t.index ["username"], name: "index_pages_on_username", unique: true, using: :lsm
    t.index ["ward_id"], name: "index_pages_on_ward_id", using: :lsm
  end

  create_table "pghero_space_stats", force: :cascade do |t|
    t.text "database"
    t.text "schema"
    t.text "relation"
    t.bigint "size"
    t.datetime "captured_at", precision: nil
    t.index ["database", "captured_at"], name: "index_pghero_space_stats_on_database_and_captured_at", using: :lsm
  end

  create_table "places", force: :cascade do |t|
    t.string "business_status"
    t.string "formatted_address"
    t.string "icon"
    t.string "icon_background_color"
    t.string "icon_mask_base_uri"
    t.string "name"
    t.boolean "permanently_closed", default: true, null: false
    t.jsonb "photos"
    t.string "place_id"
    t.jsonb "plus_code"
    t.float "rating"
    t.string "reference"
    t.jsonb "types"
    t.string "user_ratings_total"
    t.bigint "account_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "postal_code"
    t.jsonb "payload"
    t.string "country_code"
    t.integer "rank"
    t.float "total_score"
    t.string "phone"
    t.string "website"
    t.string "state"
    t.string "city"
    t.string "street"
    t.jsonb "location"
    t.jsonb "northeast"
    t.jsonb "southwest"
    t.index ["account_id"], name: "index_places_on_account_id", using: :lsm
  end

  create_table "playlist_categories", force: :cascade do |t|
    t.bigint "playlist_id", null: false
    t.bigint "music_category_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["music_category_id"], name: "index_playlist_categories_on_music_category_id", using: :lsm
    t.index ["playlist_id", "music_category_id"], name: "index_playlist_categories_on_playlist_id_and_music_category_id", unique: true, using: :lsm
    t.index ["playlist_id"], name: "index_playlist_categories_on_playlist_id", using: :lsm
  end

  create_table "playlist_histories", force: :cascade do |t|
    t.bigint "playlist_id", null: false
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_playlist_histories_on_account_id", using: :lsm
    t.index ["playlist_id", "account_id"], name: "index_playlist_histories_on_playlist_id_and_account_id", unique: true, using: :lsm
    t.index ["playlist_id"], name: "index_playlist_histories_on_playlist_id", using: :lsm
  end

  create_table "playlist_musics", force: :cascade do |t|
    t.bigint "playlist_id", null: false
    t.bigint "music_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["music_id"], name: "index_playlist_musics_on_music_id", using: :lsm
    t.index ["playlist_id"], name: "index_playlist_musics_on_playlist_id", using: :lsm
  end

  create_table "playlists", force: :cascade do |t|
    t.string "name", null: false
    t.string "code"
    t.bigint "banner_id"
    t.text "description"
    t.bigint "account_id", null: false
    t.bigint "page_owner_id"
    t.bigint "views_count", default: 0
    t.bigint "musics_count", default: 0
    t.bigint "music_category_id"
    t.string "status"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.text "note"
    t.bigint "from_account_id"
    t.boolean "created_by_admin", default: false
    t.bigint "account_approve_id"
    t.index ["account_approve_id"], name: "index_playlists_on_account_approve_id", using: :lsm
    t.index ["account_id"], name: "index_playlists_on_account_id", using: :lsm
    t.index ["from_account_id"], name: "index_playlists_on_from_account_id", using: :lsm
    t.index ["music_category_id"], name: "index_playlists_on_music_category_id", using: :lsm
  end

  create_table "poll_votes", force: :cascade do |t|
    t.bigint "account_id"
    t.bigint "poll_id"
    t.integer "choice", default: 0, null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.string "uri"
    t.index ["account_id"], name: "index_poll_votes_on_account_id", using: :lsm
    t.index ["poll_id"], name: "index_poll_votes_on_poll_id", using: :lsm
  end

  create_table "polls", force: :cascade do |t|
    t.bigint "account_id"
    t.bigint "status_id"
    t.datetime "expires_at", precision: nil
    t.string "options", default: [], null: false, array: true
    t.bigint "cached_tallies", default: [], null: false, array: true
    t.boolean "multiple", default: false, null: false
    t.boolean "hide_totals", default: false, null: false
    t.bigint "votes_count", default: 0, null: false
    t.datetime "last_fetched_at", precision: nil
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.integer "lock_version", default: 0, null: false
    t.bigint "voters_count"
    t.index ["account_id"], name: "index_polls_on_account_id", using: :lsm
    t.index ["status_id"], name: "index_polls_on_status_id", using: :lsm
  end

  create_table "post_categories", force: :cascade do |t|
    t.string "name", null: false
    t.bigint "parent_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "code"
    t.index ["parent_id"], name: "index_post_categories_on_parent_id", using: :lsm
  end

  create_table "preview_card_providers", force: :cascade do |t|
    t.string "domain", default: "", null: false
    t.string "icon_file_name"
    t.string "icon_content_type"
    t.bigint "icon_file_size"
    t.datetime "icon_updated_at", precision: nil
    t.boolean "trendable"
    t.datetime "reviewed_at", precision: nil
    t.datetime "requested_review_at", precision: nil
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["domain"], name: "index_preview_card_providers_on_domain", unique: true, using: :lsm
  end

  create_table "preview_cards", force: :cascade do |t|
    t.string "url", default: "", null: false
    t.string "title", default: "", null: false
    t.string "description", default: "", null: false
    t.string "image_file_name"
    t.string "image_content_type"
    t.integer "image_file_size"
    t.datetime "image_updated_at", precision: nil
    t.integer "type", default: 0, null: false
    t.text "html", default: "", null: false
    t.string "author_name", default: "", null: false
    t.string "author_url", default: "", null: false
    t.string "provider_name", default: "", null: false
    t.string "provider_url", default: "", null: false
    t.integer "width", default: 0, null: false
    t.integer "height", default: 0, null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.string "embed_url", default: "", null: false
    t.integer "image_storage_schema_version"
    t.string "blurhash"
    t.string "language"
    t.float "max_score"
    t.datetime "max_score_at", precision: nil
    t.boolean "trendable"
    t.integer "link_type"
    t.index ["url"], name: "index_preview_cards_on_url", unique: true, using: :lsm
  end

  create_table "preview_cards_statuses", id: false, force: :cascade do |t|
    t.bigint "preview_card_id", null: false
    t.bigint "status_id", null: false
    t.index ["status_id", "preview_card_id"], name: "index_preview_cards_statuses_on_status_id_and_preview_card_id", using: :lsm
  end

  create_table "product_attribute_informations", force: :cascade do |t|
    t.bigint "product_id", null: false
    t.bigint "product_attribute_id", null: false
    t.string "name", null: false
    t.string "value", default: [], array: true
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "unit"
    t.index ["product_attribute_id"], name: "index_product_attribute_informations_on_product_attribute_id", using: :lsm
    t.index ["product_id"], name: "index_product_attribute_informations_on_product_id", using: :lsm
  end

  create_table "product_attribute_values", force: :cascade do |t|
    t.bigint "account_id"
    t.bigint "product_attribute_id"
    t.text "value", null: false
    t.boolean "is_default", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_product_attribute_values_on_account_id", using: :lsm
    t.index ["product_attribute_id"], name: "index_product_attribute_values_on_product_attribute_id", using: :lsm
  end

  create_table "product_attributes", force: :cascade do |t|
    t.string "name", null: false
    t.string "code", null: false
    t.string "data_type", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "count_values"
    t.string "list_units", array: true
    t.index ["code"], name: "index_product_attributes_on_code", unique: true, using: :lsm
  end

  create_table "product_categories", force: :cascade do |t|
    t.string "text"
    t.bigint "parent_category_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "icon"
    t.bigint "reference_id"
    t.boolean "has_children"
    t.string "parent_tree", default: [], array: true
    t.index ["parent_category_id"], name: "index_product_categories_on_parent_category_id", using: :lsm
  end

  create_table "product_followers", force: :cascade do |t|
    t.bigint "product_id"
    t.bigint "account_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_product_followers_on_account_id", using: :lsm
    t.index ["product_id"], name: "index_product_followers_on_product_id", using: :lsm
  end

  create_table "product_image_attachments", force: :cascade do |t|
    t.bigint "product_id"
    t.bigint "attachment_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["product_id"], name: "index_product_image_attachments_on_product_id", using: :lsm
  end

  create_table "product_invitations", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "product_id", null: false
    t.bigint "target_account_id", null: false
    t.string "status"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_product_invitations_on_account_id", using: :lsm
    t.index ["product_id"], name: "index_product_invitations_on_product_id", using: :lsm
  end

  create_table "product_keywords", force: :cascade do |t|
    t.string "name", null: false
    t.bigint "product_category_id"
    t.bigint "score", default: 1, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["product_category_id"], name: "index_product_keywords_on_product_category_id", using: :lsm
  end

  create_table "product_options", force: :cascade do |t|
    t.bigint "product_id"
    t.string "name", null: false
    t.string "position", null: false
    t.string "values", default: [], null: false, array: true
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["product_id"], name: "index_product_options_on_product_id", using: :lsm
  end

  create_table "product_ratings", force: :cascade do |t|
    t.bigint "account_id"
    t.bigint "product_id"
    t.bigint "order_id"
    t.bigint "product_variant_id"
    t.bigint "comment_id"
    t.integer "rating_point"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "allow_update_rating", default: true
    t.bigint "page_id"
    t.index ["account_id"], name: "index_product_ratings_on_account_id", using: :lsm
    t.index ["order_id"], name: "index_product_ratings_on_order_id", using: :lsm
    t.index ["page_id"], name: "index_product_ratings_on_page_id", using: :lsm
    t.index ["product_id"], name: "index_product_ratings_on_product_id", using: :lsm
    t.index ["product_variant_id"], name: "index_product_ratings_on_product_variant_id", using: :lsm
  end

  create_table "product_search_histories", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.string "search_params"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_product_search_histories_on_account_id", using: :lsm
  end

  create_table "product_variants", force: :cascade do |t|
    t.bigint "product_id"
    t.string "title", null: false
    t.float "price", null: false
    t.float "compare_at_price"
    t.string "sku"
    t.integer "position", null: false
    t.string "option1"
    t.string "option2"
    t.float "weight"
    t.string "weight_unit"
    t.integer "inventory_quantity", null: false
    t.integer "old_inventory_quantity", null: false
    t.bigint "image_id"
    t.boolean "requires_shipping"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.float "sale_price"
    t.integer "sale_quantity"
    t.index ["product_id"], name: "index_product_variants_on_product_id", using: :lsm
  end

  create_table "products", force: :cascade do |t|
    t.bigint "account_id"
    t.bigint "page_id"
    t.string "title", null: false
    t.bigint "product_images_id"
    t.bigint "product_video_id"
    t.string "description"
    t.bigint "product_category_id", null: false
    t.integer "visibility", default: 0, null: false
    t.float "rating", default: 0.0
    t.integer "sold", default: 0
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "rating_count", default: 0
    t.integer "rating_sum", default: 0
    t.integer "followers_count", default: 0
    t.boolean "is_active", default: true
    t.bigint "brand_id"
    t.integer "weight_package"
    t.integer "length_package"
    t.integer "width_package"
    t.integer "height_package"
    t.boolean "pre_order"
    t.string "condition"
    t.integer "days_to_ship"
    t.bigint "flash_sale_id"
    t.bigint "size_chart_id"
    t.bigint "bundle_deal_id"
    t.jsonb "location"
    t.index ["account_id"], name: "index_products_on_account_id", using: :lsm
    t.index ["brand_id"], name: "index_products_on_brand_id", using: :lsm
    t.index ["bundle_deal_id"], name: "index_products_on_bundle_deal_id", using: :lsm
    t.index ["flash_sale_id"], name: "index_products_on_flash_sale_id", using: :lsm
    t.index ["page_id"], name: "index_products_on_page_id", using: :lsm
    t.index ["size_chart_id"], name: "index_products_on_size_chart_id", using: :lsm
  end

  create_table "project_followers", force: :cascade do |t|
    t.bigint "project_id"
    t.bigint "account_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_project_followers_on_account_id", using: :lsm
    t.index ["project_id"], name: "index_project_followers_on_project_id", using: :lsm
  end

  create_table "project_groups", force: :cascade do |t|
    t.bigint "project_id", null: false
    t.bigint "group_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["group_id"], name: "index_project_groups_on_group_id", using: :lsm
    t.index ["project_id"], name: "index_project_groups_on_project_id", using: :lsm
  end

  create_table "project_hosts", force: :cascade do |t|
    t.bigint "project_id", null: false
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "page_owner_id"
    t.index ["account_id"], name: "index_project_hosts_on_account_id", using: :lsm
    t.index ["page_owner_id"], name: "index_project_hosts_on_page_owner_id", using: :lsm
    t.index ["project_id"], name: "index_project_hosts_on_project_id", using: :lsm
  end

  create_table "project_invitation_hosts", force: :cascade do |t|
    t.bigint "project_id", null: false
    t.bigint "account_id"
    t.bigint "target_account_id", null: false
    t.string "status"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "page_owner_id"
    t.index ["account_id"], name: "index_project_invitation_hosts_on_account_id", using: :lsm
    t.index ["page_owner_id"], name: "index_project_invitation_hosts_on_page_owner_id", using: :lsm
    t.index ["project_id"], name: "index_project_invitation_hosts_on_project_id", using: :lsm
  end

  create_table "project_invitations", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "project_id", null: false
    t.bigint "target_account_id", null: false
    t.string "status"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_project_invitations_on_account_id", using: :lsm
    t.index ["project_id"], name: "index_project_invitations_on_project_id", using: :lsm
  end

  create_table "project_pages", force: :cascade do |t|
    t.bigint "project_id", null: false
    t.bigint "page_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["page_id"], name: "index_project_pages_on_page_id", using: :lsm
    t.index ["project_id"], name: "index_project_pages_on_project_id", using: :lsm
  end

  create_table "project_reports", force: :cascade do |t|
    t.bigint "project_id", null: false
    t.bigint "account_id", null: false
    t.bigint "report_category_id", null: false
    t.text "note"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_project_reports_on_account_id", using: :lsm
    t.index ["project_id"], name: "index_project_reports_on_project_id", using: :lsm
    t.index ["report_category_id"], name: "index_project_reports_on_report_category_id", using: :lsm
  end

  create_table "project_request_invests", force: :cascade do |t|
    t.string "name"
    t.string "company"
    t.string "address"
    t.string "email"
    t.string "phone_number"
    t.bigint "amount"
    t.bigint "share"
    t.string "status"
    t.bigint "account_id", null: false
    t.bigint "project_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "account_approve_id"
    t.index ["account_approve_id"], name: "index_project_request_invests_on_account_approve_id", using: :lsm
    t.index ["account_id"], name: "index_project_request_invests_on_account_id", using: :lsm
    t.index ["project_id"], name: "index_project_request_invests_on_project_id", using: :lsm
  end

  create_table "projects", force: :cascade do |t|
    t.bigint "account_id"
    t.string "title", null: false
    t.string "description_project", null: false
    t.string "description_company", null: false
    t.bigint "category_id", null: false
    t.bigint "banner_id"
    t.string "plan", null: false
    t.float "target_value", null: false
    t.float "real_value", default: 0.0
    t.datetime "start_date", precision: nil, null: false
    t.datetime "due_date", precision: nil, null: false
    t.integer "followers_count", default: 0
    t.integer "backers_count", default: 0
    t.text "status"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "page_owner_id"
    t.integer "visibility", default: 0
    t.bigint "page_id"
    t.text "address"
    t.text "risks"
    t.text "refund_policy"
    t.text "note"
    t.string "phone_number"
    t.bigint "introduction_video_id"
    t.bigint "identity_card_front_id"
    t.bigint "identity_card_back_id"
    t.bigint "business_license_id"
    t.bigint "identity_verification_video_id"
    t.bigint "commitment_form_id"
    t.bigint "pitchdeck_id"
    t.bigint "moderator_id"
    t.float "donate_value", default: 0.0
    t.bigint "statuses_count", default: 0
    t.bigint "shares_count", default: 0
    t.bigint "from_account_id"
    t.integer "project_donates_count", default: 0
    t.datetime "approval_time", precision: nil
    t.bigint "account_approve_id"
    t.bigint "complain_id"
    t.bigint "report_violation_id"
    t.jsonb "location"
    t.index ["account_approve_id"], name: "index_projects_on_account_approve_id", using: :lsm
    t.index ["account_id"], name: "index_projects_on_account_id", using: :lsm
    t.index ["business_license_id"], name: "index_projects_on_business_license_id", using: :lsm
    t.index ["commitment_form_id"], name: "index_projects_on_commitment_form_id", using: :lsm
    t.index ["complain_id"], name: "index_projects_on_complain_id", using: :lsm
    t.index ["from_account_id"], name: "index_projects_on_from_account_id", using: :lsm
    t.index ["identity_card_back_id"], name: "index_projects_on_identity_card_back_id", using: :lsm
    t.index ["identity_card_front_id"], name: "index_projects_on_identity_card_front_id", using: :lsm
    t.index ["identity_verification_video_id"], name: "index_projects_on_identity_verification_video_id", using: :lsm
    t.index ["introduction_video_id"], name: "index_projects_on_introduction_video_id", using: :lsm
    t.index ["moderator_id"], name: "index_projects_on_moderator_id", using: :lsm
    t.index ["page_id"], name: "index_projects_on_page_id", using: :lsm
    t.index ["page_owner_id"], name: "index_projects_on_page_owner_id", using: :lsm
    t.index ["pitchdeck_id"], name: "index_projects_on_pitchdeck_id", using: :lsm
    t.index ["report_violation_id"], name: "index_projects_on_report_violation_id", using: :lsm
  end

  create_table "provinces", force: :cascade do |t|
    t.integer "__gid"
    t.string "name"
    t.string "code"
    t.integer "province_id"
    t.string "province_name"
    t.integer "country_id"
    t.integer "province_code"
    t.string "name_extension"
    t.integer "is_enable"
    t.integer "region_id"
    t.integer "region_cpn"
    t.boolean "can_update_cod"
    t.integer "status"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.jsonb "geometry"
    t.jsonb "center_point"
  end

  create_table "recruit_applies", force: :cascade do |t|
    t.bigint "recruit_id", null: false
    t.bigint "account_id", null: false
    t.string "status"
    t.text "template"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.jsonb "account_information"
    t.index ["account_id"], name: "index_recruit_applies_on_account_id", using: :lsm
    t.index ["recruit_id"], name: "index_recruit_applies_on_recruit_id", using: :lsm
  end

  create_table "recruit_categories", force: :cascade do |t|
    t.string "text", null: false
    t.string "code"
    t.string "icon"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "recruit_followers", force: :cascade do |t|
    t.bigint "recruit_id"
    t.bigint "account_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["recruit_id"], name: "index_recruit_followers_on_recruit_id", using: :lsm
  end

  create_table "recruit_invitations", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "recruit_id", null: false
    t.bigint "target_account_id", null: false
    t.string "status"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_recruit_invitations_on_account_id", using: :lsm
    t.index ["recruit_id"], name: "index_recruit_invitations_on_recruit_id", using: :lsm
  end

  create_table "recruits", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "page_id"
    t.string "title", null: false
    t.bigint "recruit_category_id", null: false
    t.text "job_description", null: false
    t.text "company_description", null: false
    t.text "requirement", null: false
    t.text "benefits", null: false
    t.text "work_experience"
    t.integer "working_form"
    t.integer "level"
    t.integer "recruitments_count"
    t.integer "gender"
    t.float "salary_min"
    t.float "salary_max"
    t.datetime "due_date", precision: nil
    t.integer "followers_count", default: 0
    t.integer "candidates_count", default: 0
    t.integer "visibility", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "page_owner_id"
    t.bigint "banner_id"
    t.text "address"
    t.integer "recruit_applys_count", default: 0
    t.bigint "province_id"
    t.bigint "district_id"
    t.bigint "ward_id"
    t.string "status", default: "active"
    t.bigint "report_violation_id"
    t.bigint "complain_id"
    t.jsonb "location"
    t.index ["account_id"], name: "index_recruits_on_account_id", using: :lsm
    t.index ["banner_id"], name: "index_recruits_on_banner_id", using: :lsm
    t.index ["complain_id"], name: "index_recruits_on_complain_id", using: :lsm
    t.index ["district_id"], name: "index_recruits_on_district_id", using: :lsm
    t.index ["page_id"], name: "index_recruits_on_page_id", using: :lsm
    t.index ["page_owner_id"], name: "index_recruits_on_page_owner_id", using: :lsm
    t.index ["province_id"], name: "index_recruits_on_province_id", using: :lsm
    t.index ["report_violation_id"], name: "index_recruits_on_report_violation_id", using: :lsm
    t.index ["ward_id"], name: "index_recruits_on_ward_id", using: :lsm
  end

  create_table "refund_requests", force: :cascade do |t|
    t.bigint "account_id"
    t.bigint "order_id"
    t.bigint "media_id"
    t.bigint "image_1_id"
    t.bigint "image_2_id"
    t.bigint "image_3_id"
    t.string "status"
    t.string "shop_comfirm"
    t.string "buyer_description"
    t.string "shop_description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_refund_requests_on_account_id", using: :lsm
    t.index ["order_id"], name: "index_refund_requests_on_order_id", using: :lsm
  end

  create_table "relationship_categories", force: :cascade do |t|
    t.string "code"
    t.string "name"
    t.boolean "has_partner", default: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "relays", force: :cascade do |t|
    t.string "inbox_url", default: "", null: false
    t.string "follow_activity_id"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.integer "state", default: 0, null: false
  end

  create_table "report_categories", force: :cascade do |t|
    t.string "text", null: false
    t.string "code"
    t.string "description"
    t.bigint "parent_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "type_report"
    t.index ["parent_id"], name: "index_report_categories_on_parent_id", using: :lsm
  end

  create_table "report_notes", force: :cascade do |t|
    t.text "content", null: false
    t.bigint "report_id", null: false
    t.bigint "account_id", null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["account_id"], name: "index_report_notes_on_account_id", using: :lsm
    t.index ["report_id"], name: "index_report_notes_on_report_id", using: :lsm
  end

  create_table "report_violation_attachments", force: :cascade do |t|
    t.bigint "report_violation_id"
    t.bigint "media_attachment_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["media_attachment_id"], name: "index_report_violation_attachments_on_media_attachment_id", using: :lsm
    t.index ["report_violation_id"], name: "index_report_violation_attachments_on_report_violation_id", using: :lsm
  end

  create_table "report_violations", force: :cascade do |t|
    t.bigint "entity_id"
    t.string "entity_type"
    t.bigint "report_category_id", null: false
    t.integer "report_violation_status", default: 0
    t.text "note"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "account_id"
    t.string "note_admin"
    t.bigint "account_approve_id"
    t.index ["account_approve_id"], name: "index_report_violations_on_account_approve_id", using: :lsm
    t.index ["account_id"], name: "index_report_violations_on_account_id", using: :lsm
    t.index ["report_category_id"], name: "index_report_violations_on_report_category_id", using: :lsm
  end

  create_table "reports", force: :cascade do |t|
    t.bigint "status_ids", default: [], null: false, array: true
    t.text "comment", default: "", null: false
    t.boolean "action_taken", default: false, null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.bigint "account_id", null: false
    t.bigint "action_taken_by_account_id"
    t.bigint "target_account_id", null: false
    t.bigint "assigned_account_id"
    t.string "uri"
    t.boolean "forwarded"
    t.integer "category", limit: 2
    t.bigint "report_category_id"
    t.integer "report_status"
    t.bigint "account_approve_id"
    t.index ["account_approve_id"], name: "index_reports_on_account_approve_id", using: :lsm
    t.index ["account_id"], name: "index_reports_on_account_id", using: :lsm
    t.index ["report_category_id"], name: "index_reports_on_report_category_id", using: :lsm
    t.index ["target_account_id"], name: "index_reports_on_target_account_id", using: :lsm
  end

  create_table "request_change_title_pages", force: :cascade do |t|
    t.bigint "page_id"
    t.string "new_title"
    t.string "note_admin"
    t.bigint "account_id"
    t.bigint "account_approve_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_request_change_title_pages_on_account_id", using: :lsm
    t.index ["page_id"], name: "index_request_change_title_pages_on_page_id", using: :lsm
  end

  create_table "rules", force: :cascade do |t|
    t.integer "priority", default: 0, null: false
    t.datetime "deleted_at", precision: nil
    t.text "text", default: "", null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
  end

  create_table "sale_product_variants", force: :cascade do |t|
    t.bigint "flash_sale_id", null: false
    t.bigint "product_variant_id", null: false
    t.float "sale_price"
    t.integer "sale_quantity"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "active", default: false
    t.index ["flash_sale_id"], name: "index_sale_product_variants_on_flash_sale_id", using: :lsm
    t.index ["product_variant_id"], name: "index_sale_product_variants_on_product_variant_id", using: :lsm
  end

  create_table "scheduled_statuses", force: :cascade do |t|
    t.bigint "account_id"
    t.datetime "scheduled_at", precision: nil
    t.jsonb "params"
    t.bigint "status_id"
    t.string "fail_reason"
    t.index ["account_id"], name: "index_scheduled_statuses_on_account_id", using: :lsm
    t.index ["scheduled_at"], name: "index_scheduled_statuses_on_scheduled_at", using: :lsm
    t.index ["status_id"], name: "index_scheduled_statuses_on_status_id", using: :lsm
  end

  create_table "search_histories", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.string "keyword", null: false
    t.bigint "entity_id"
    t.string "entity_type"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "search_type"
    t.index ["account_id"], name: "index_search_histories_on_account_id", using: :lsm
  end

  create_table "series", force: :cascade do |t|
    t.string "banner_file_name"
    t.string "banner_content_type"
    t.bigint "banner_file_size"
    t.datetime "banner_updated_at", precision: nil
    t.string "avatar_file_name"
    t.string "avatar_content_type"
    t.bigint "avatar_file_size"
    t.datetime "avatar_updated_at", precision: nil
    t.string "title"
    t.string "description"
    t.integer "media_count", default: 0
    t.integer "visibility", default: 9, null: false
    t.bigint "account_id", null: false
    t.bigint "page_id", null: false
    t.datetime "last_status_at", precision: nil
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "followers_count", default: 0
    t.index ["account_id"], name: "index_series_on_account_id", using: :lsm
    t.index ["page_id"], name: "index_series_on_page_id", using: :lsm
  end

  create_table "series_follows", force: :cascade do |t|
    t.bigint "series_id", null: false
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_series_follows_on_account_id", using: :lsm
    t.index ["series_id"], name: "index_series_follows_on_series_id", using: :lsm
  end

  create_table "session_activations", force: :cascade do |t|
    t.string "session_id", null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.string "user_agent", default: "", null: false
    t.inet "ip"
    t.bigint "access_token_id"
    t.bigint "user_id", null: false
    t.bigint "web_push_subscription_id"
    t.index ["access_token_id"], name: "index_session_activations_on_access_token_id", using: :lsm
    t.index ["session_id"], name: "index_session_activations_on_session_id", unique: true, using: :lsm
    t.index ["user_id"], name: "index_session_activations_on_user_id", using: :lsm
  end

  create_table "settings", force: :cascade do |t|
    t.string "var", null: false
    t.text "value"
    t.string "thing_type"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.bigint "thing_id"
    t.index ["thing_type", "thing_id", "var"], name: "index_settings_on_thing_type_and_thing_id_and_var", unique: true, using: :lsm
  end

  create_table "shopping_carts", force: :cascade do |t|
    t.bigint "account_id"
    t.integer "product_count", default: 0
    t.integer "total_count", default: 0
    t.float "subtotal", default: 0.0
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_shopping_carts_on_account_id", using: :lsm
  end

  create_table "shortcuts", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "entity_id"
    t.string "entity_type"
    t.string "status", default: "auto"
    t.index ["account_id"], name: "index_shortcuts_on_account_id", using: :lsm
  end

  create_table "site_uploads", force: :cascade do |t|
    t.string "var", default: "", null: false
    t.string "file_file_name"
    t.string "file_content_type"
    t.integer "file_file_size"
    t.datetime "file_updated_at", precision: nil
    t.json "meta"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["var"], name: "index_site_uploads_on_var", unique: true, using: :lsm
  end

  create_table "size_chart_categories", force: :cascade do |t|
    t.string "title", null: false
    t.bigint "product_category_ids", default: [], array: true
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "size_chart_informations", force: :cascade do |t|
    t.bigint "size_chart_id"
    t.bigint "measurement_id"
    t.string "title"
    t.string "value"
    t.string "line"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["measurement_id"], name: "index_size_chart_informations_on_measurement_id", using: :lsm
    t.index ["size_chart_id"], name: "index_size_chart_informations_on_size_chart_id", using: :lsm
  end

  create_table "size_charts", force: :cascade do |t|
    t.bigint "account_id"
    t.bigint "page_id"
    t.string "title", null: false
    t.bigint "measurement_ids", default: [], array: true
    t.string "measurements_unit"
    t.bigint "size_chart_category_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_size_charts_on_account_id", using: :lsm
    t.index ["page_id"], name: "index_size_charts_on_page_id", using: :lsm
  end

  create_table "social_categories", force: :cascade do |t|
    t.string "name", null: false
    t.string "icon"
    t.string "url", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "songlist_musics", force: :cascade do |t|
    t.bigint "music_id", null: false
    t.bigint "songlist_id", null: false
    t.float "position", default: 0.0
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["music_id"], name: "index_songlist_musics_on_music_id", using: :lsm
    t.index ["songlist_id"], name: "index_songlist_musics_on_songlist_id", using: :lsm
  end

  create_table "songlists", force: :cascade do |t|
    t.string "name", null: false
    t.bigint "account_id", null: false
    t.bigint "banner_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_songlists_on_account_id", using: :lsm
  end

  create_table "sound_collections", force: :cascade do |t|
    t.bigint "page_id", null: false
    t.bigint "account_id", null: false
    t.string "title", null: false
    t.integer "category", null: false
    t.integer "genres", null: false
    t.integer "moods", null: false
    t.integer "durations", null: false
    t.integer "vocals", null: false
    t.integer "tempos", null: false
    t.string "url"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "sounds", force: :cascade do |t|
    t.string "name"
    t.bigint "account_id", null: false
    t.bigint "media_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "author"
    t.bigint "banner_id"
    t.bigint "account_approve_id"
    t.string "status", default: "pending"
    t.index ["account_approve_id"], name: "index_sounds_on_account_approve_id", using: :lsm
    t.index ["account_id"], name: "index_sounds_on_account_id", using: :lsm
    t.index ["banner_id"], name: "index_sounds_on_banner_id", using: :lsm
  end

  create_table "status_activities", force: :cascade do |t|
    t.string "name", null: false
    t.string "url"
    t.bigint "parent_id"
    t.string "data_type", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["parent_id"], name: "index_status_activities_on_parent_id", using: :lsm
  end

  create_table "status_backgrounds", force: :cascade do |t|
    t.string "name", null: false
    t.string "url"
    t.jsonb "style"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "category_name"
  end

  create_table "status_pins", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "status_id", null: false
    t.datetime "created_at", precision: nil, default: -> { "now()" }, null: false
    t.datetime "updated_at", precision: nil, default: -> { "now()" }, null: false
    t.index ["account_id", "status_id"], name: "index_status_pins_on_account_id_and_status_id", unique: true, using: :lsm
  end

  create_table "status_questions", force: :cascade do |t|
    t.bigint "status_id", null: false
    t.bigint "account_id", null: false
    t.string "content", null: false
    t.string "color"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_status_questions_on_account_id", using: :lsm
    t.index ["status_id"], name: "index_status_questions_on_status_id", using: :lsm
  end

  create_table "status_series", force: :cascade do |t|
    t.bigint "series_id", null: false
    t.bigint "status_id", null: false
    t.float "order", default: 0.0
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["series_id"], name: "index_status_series_on_series_id", using: :lsm
    t.index ["status_id", "series_id"], name: "index_status_series_on_status_id_and_series_id", unique: true, using: :lsm
  end

  create_table "status_stats", force: :cascade do |t|
    t.bigint "status_id", null: false
    t.bigint "replies_count", default: 0, null: false
    t.bigint "reblogs_count", default: 0, null: false
    t.bigint "favourites_count", default: 0, null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.integer "custom_likes_count"
    t.integer "custom_hahas_count"
    t.integer "custom_angrys_count"
    t.integer "custom_loves_count"
    t.integer "custom_sads_count"
    t.integer "custom_wows_count"
    t.integer "custom_yays_count"
    t.bigint "replies_total", default: 0
    t.bigint "impressions", default: 0
    t.bigint "people_reached", default: 0
    t.bigint "engagement", default: 0
    t.bigint "link_clicks", default: 0
    t.bigint "view_3s", default: 0
    t.bigint "view_60s", default: 0
    t.bigint "viewers", default: 0
    t.integer "custom_comment_count"
    t.bigint "commenters_count", default: 0
    t.bigint "reblogers_count", default: 0
    t.index ["status_id"], name: "index_status_stats_on_status_id", unique: true, using: :lsm
  end

  create_table "status_tags", force: :cascade do |t|
    t.bigint "status_id", null: false
    t.bigint "entity_id"
    t.string "entity_type"
    t.boolean "silent", default: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "account_id"
    t.string "position"
    t.string "mentions_status", default: "pending"
    t.index ["account_id"], name: "index_status_tags_on_account_id", using: :lsm
    t.index ["entity_id"], name: "index_status_tags_on_entity_id", using: :lsm
    t.index ["status_id"], name: "index_status_tags_on_status_id", using: :lsm
  end

  create_table "status_targets", force: :cascade do |t|
    t.bigint "status_id", null: false
    t.bigint "account_id", null: false
    t.string "content", null: false
    t.string "color"
    t.string "target_status"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_status_targets_on_account_id", using: :lsm
    t.index ["status_id"], name: "index_status_targets_on_status_id", using: :lsm
  end

  create_table "statuses", id: :bigint, default: -> { "timestamp_id('statuses'::text)" }, force: :cascade do |t|
    t.string "uri"
    t.text "text", default: ""
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.bigint "in_reply_to_id"
    t.bigint "reblog_of_id"
    t.string "url"
    t.boolean "sensitive", default: false, null: false
    t.integer "visibility", default: 0, null: false
    t.text "spoiler_text", default: "", null: false
    t.boolean "reply", default: false, null: false
    t.string "language"
    t.bigint "conversation_id"
    t.boolean "local"
    t.bigint "account_id", null: false
    t.bigint "application_id"
    t.bigint "in_reply_to_account_id"
    t.bigint "poll_id"
    t.datetime "deleted_at", precision: nil
    t.jsonb "extra_body"
    t.bigint "status_background_id"
    t.bigint "status_activity_id"
    t.bigint "group_id"
    t.datetime "revised_at", precision: nil
    t.text "note"
    t.bigint "place_id"
    t.string "post_type", default: "default"
    t.bigint "page_id"
    t.bigint "tagable_page_id"
    t.bigint "album_id"
    t.bigint "event_id"
    t.bigint "status_question_id"
    t.bigint "page_owner_id"
    t.bigint "shared_page_id"
    t.bigint "shared_group_id"
    t.bigint "shared_event_id"
    t.boolean "off_comment", default: false
    t.bigint "target_account_id"
    t.string "comment_moderation", default: "public"
    t.bigint "status_target_id"
    t.boolean "hidden", default: false
    t.bigint "project_id"
    t.bigint "shared_project_id"
    t.bigint "shared_recruit_id"
    t.integer "processing", default: 0
    t.bigint "course_id"
    t.bigint "shared_course_id"
    t.string "post_id"
    t.bigint "product_id"
    t.bigint "shared_product_id"
    t.bigint "post_category_id"
    t.string "related_category", default: [], array: true
    t.string "livestream_type"
    t.bigint "shared_music_id"
    t.boolean "source_deleted", default: false
    t.jsonb "share_product_or_course"
    t.integer "count_report", default: 0
    t.bigint "backdated_timestamp"
    t.datetime "backdated_time"
    t.bigint "share_status_account_id"
    t.bigint "share_status_page_id"
    t.index ["account_id", "id", "visibility", "updated_at"], name: "index_statuses_20190820", order: { id: :desc }, where: "(deleted_at IS NULL)", using: :lsm
    t.index ["account_id", "id"], name: "idx_statuses_account_id_id_desc", order: { id: :desc }, using: :lsm
    t.index ["account_id", "page_owner_id"], name: "idx_statuses_account_page_owner", using: :lsm
    t.index ["album_id"], name: "index_statuses_on_album_id", using: :lsm
    t.index ["backdated_timestamp"], name: "idx_statuses_backdated_timestam_desc", order: :desc, using: :lsm
    t.index ["backdated_timestamp"], name: "index_statuses_on_backdated_timestamp", using: :lsm
    t.index ["course_id", "id"], name: "index_statuses_on_course_id_id_desc", using: :lsm
    t.index ["event_id", "id"], name: "idx_statuses_event_id_id_desc", order: { id: :desc }, using: :lsm
    t.index ["group_id", "id"], name: "idx_statuses_group_id_id_desc", order: { id: :desc }, using: :lsm
    t.index ["id", "account_id"], name: "index_statuses_local_20190824", order: { id: :desc }, where: "((local OR (uri IS NULL)) AND (deleted_at IS NULL) AND (visibility = 0) AND (reblog_of_id IS NULL) AND ((NOT reply) OR (in_reply_to_account_id = account_id)))", using: :lsm
    t.index ["id"], name: "idx_statuses_id_desc", order: :desc, using: :lsm
    t.index ["in_reply_to_account_id"], name: "index_statuses_on_in_reply_to_account_id", using: :lsm
    t.index ["in_reply_to_id"], name: "index_statuses_on_in_reply_to_id", using: :lsm
    t.index ["page_id", "backdated_timestamp"], name: "idx_statuses_page_id_backdated_timestamp_desc", order: { backdated_timestamp: :desc }, using: :lsm
    t.index ["page_id"], name: "index_statuses_on_page_id", using: :lsm
    t.index ["page_owner_id"], name: "index_statuses_on_page_owner_id", using: :lsm
    t.index ["place_id"], name: "index_statuses_on_place_id", using: :lsm
    t.index ["post_category_id"], name: "index_statuses_on_post_category_id", using: :lsm
    t.index ["project_id", "id"], name: "idx_statuses_project_id_id_desc", order: { id: :desc }, using: :lsm
    t.index ["reblog_of_id", "account_id"], name: "index_statuses_on_reblog_of_id_and_account_id", using: :lsm
    t.index ["share_status_account_id"], name: "index_statuses_on_share_status_account_id", using: :lsm
    t.index ["share_status_page_id"], name: "index_statuses_on_share_status_page_id", using: :lsm
    t.index ["shared_course_id"], name: "index_statuses_on_shared_course_id", using: :lsm
    t.index ["shared_event_id"], name: "index_statuses_on_shared_event_id", using: :lsm
    t.index ["shared_group_id"], name: "index_statuses_on_shared_group_id", using: :lsm
    t.index ["shared_music_id"], name: "index_statuses_on_shared_music_id", using: :lsm
    t.index ["shared_page_id"], name: "index_statuses_on_shared_page_id", using: :lsm
    t.index ["shared_product_id"], name: "index_statuses_on_shared_product_id", using: :lsm
    t.index ["shared_project_id"], name: "index_statuses_on_shared_project_id", using: :lsm
    t.index ["shared_recruit_id"], name: "index_statuses_on_shared_recruit_id", using: :lsm
    t.index ["status_question_id"], name: "index_statuses_on_status_question_id", using: :lsm
    t.index ["status_target_id"], name: "index_statuses_on_status_target_id", using: :lsm
    t.index ["tagable_page_id"], name: "index_statuses_on_tagable_page_id", using: :lsm
    t.index ["target_account_id", "id"], name: "idx_statuses_target_account_id_id_desc", order: { id: :desc }, using: :lsm
    t.index ["target_account_id"], name: "index_statuses_on_target_account_id", using: :lsm
    t.index ["uri"], name: "index_statuses_on_uri", unique: true, using: :lsm
  end

  create_table "statuses_tags", id: false, force: :cascade do |t|
    t.bigint "status_id", null: false
    t.bigint "tag_id", null: false
    t.index ["status_id"], name: "index_statuses_tags_on_status_id", using: :lsm
    t.index ["tag_id", "status_id"], name: "index_statuses_tags_on_tag_id_and_status_id", unique: true, using: :lsm
    t.index ["tag_id"], name: "index_statuses_tags_on_tag_id", using: :lsm
  end

  create_table "suggestion_post_categories", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "post_category_id", null: false
    t.integer "views_count", default: 1, null: false
    t.string "source_type"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "system_keys", force: :cascade do |t|
    t.binary "key"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
  end

  create_table "tags", force: :cascade do |t|
    t.string "name", default: "", null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.boolean "usable"
    t.boolean "trendable"
    t.boolean "listable"
    t.datetime "reviewed_at", precision: nil
    t.datetime "requested_review_at", precision: nil
    t.datetime "last_status_at", precision: nil
    t.float "max_score"
    t.datetime "max_score_at", precision: nil
    t.boolean "momentable"
    t.bigint "account_approve_id"
    t.index ["account_approve_id"], name: "index_tags_on_account_approve_id", using: :lsm
    t.index ["name"], name: "index_tags_on_name", using: :lsm
  end

  create_table "tombstones", force: :cascade do |t|
    t.bigint "account_id"
    t.string "uri", null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.boolean "by_moderator"
  end

  create_table "transactions", force: :cascade do |t|
    t.bigint "account_id"
    t.bigint "target_account_id"
    t.string "note"
    t.integer "source_transaction"
    t.string "source_transaction_id"
    t.bigint "amount"
    t.string "token"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "entity_id"
    t.string "entity_type"
    t.bigint "order_id"
    t.string "status", default: "pending"
    t.bigint "transaction_number"
    t.bigint "page_id"
    t.bigint "ecoin_amount"
    t.string "transaction_type"
  end

  create_table "un_friend_suggestions", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "target_account_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_un_friend_suggestions_on_account_id", using: :lsm
  end

  create_table "unavailable_domains", force: :cascade do |t|
    t.string "domain", default: "", null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
  end

  create_table "user_invite_requests", force: :cascade do |t|
    t.bigint "user_id"
    t.text "text"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
  end

  create_table "user_menus", force: :cascade do |t|
    t.integer "user_id"
    t.integer "admin_menu_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "users", force: :cascade do |t|
    t.string "email", default: "", null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.string "encrypted_password", default: "", null: false
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at", precision: nil
    t.datetime "remember_created_at", precision: nil
    t.integer "sign_in_count", default: 0, null: false
    t.datetime "current_sign_in_at", precision: nil
    t.datetime "last_sign_in_at", precision: nil
    t.inet "current_sign_in_ip"
    t.inet "last_sign_in_ip"
    t.boolean "admin", default: false, null: false
    t.string "confirmation_token"
    t.datetime "confirmed_at", precision: nil
    t.datetime "confirmation_sent_at", precision: nil
    t.string "unconfirmed_email"
    t.string "locale"
    t.string "encrypted_otp_secret"
    t.string "encrypted_otp_secret_iv"
    t.string "encrypted_otp_secret_salt"
    t.integer "consumed_timestep"
    t.boolean "otp_required_for_login", default: false, null: false
    t.datetime "last_emailed_at", precision: nil
    t.string "otp_backup_codes", array: true
    t.string "filtered_languages", default: [], null: false, array: true
    t.bigint "account_id", null: false
    t.boolean "disabled", default: false, null: false
    t.boolean "moderator", default: false, null: false
    t.bigint "invite_id"
    t.string "remember_token"
    t.string "chosen_languages", array: true
    t.bigint "created_by_application_id"
    t.boolean "approved", default: true, null: false
    t.string "sign_in_token"
    t.datetime "sign_in_token_sent_at", precision: nil
    t.string "webauthn_id"
    t.inet "sign_up_ip"
    t.boolean "skip_sign_in_token"
    t.string "provider"
    t.string "uid"
    t.string "phone_number"
    t.boolean "verify"
    t.string "otp_secret"
    t.string "partner_roll"
    t.string "otp_code"
    t.boolean "email_verified"
    t.boolean "is_private_email"
    t.timestamptz "hr_created_at"
    t.timestamptz "hr_updated_at"
    t.jsonb "location_temp"
    t.index ["account_id"], name: "index_users_on_account_id", using: :lsm
  end

  create_table "videos", id: :serial, force: :cascade do |t|
    t.text "name"
    t.float "vectors", array: true
  end

  create_table "vouchers", force: :cascade do |t|
    t.bigint "page_id"
    t.bigint "account_id"
    t.string "title", null: false
    t.string "code", null: false
    t.datetime "start_time", precision: nil, null: false
    t.datetime "end_time", precision: nil, null: false
    t.boolean "display_voucher_early"
    t.datetime "start_save_time", precision: nil
    t.string "voucher_type", null: false
    t.string "reward_type", null: false
    t.string "discount_type", null: false
    t.integer "amount", null: false
    t.integer "maximum_discount_price"
    t.integer "minimum_basket_price", null: false
    t.integer "usage_quantity", null: false
    t.integer "max_distribution_per_buyer", null: false
    t.string "display_setting", null: false
    t.string "applicable_products", null: false
    t.bigint "product_ids", default: [], array: true
    t.integer "used_count", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "wards", force: :cascade do |t|
    t.string "ward_code", null: false
    t.integer "district_id", null: false
    t.string "ward_name", null: false
    t.string "name_extension", default: [], array: true
    t.integer "support_type"
    t.integer "deliver_type"
    t.boolean "can_update_cod"
    t.integer "status"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "watch_histories", force: :cascade do |t|
    t.bigint "status_id", null: false
    t.bigint "account_id", null: false
    t.string "action_type", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "status_id", "action_type"], name: "unique_watch_history_index", unique: true, using: :lsm
  end

  create_table "web_push_subscriptions", force: :cascade do |t|
    t.string "endpoint", null: false
    t.string "key_p256dh", null: false
    t.string "key_auth", null: false
    t.json "data"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.bigint "access_token_id"
    t.bigint "user_id"
  end

  create_table "web_settings", force: :cascade do |t|
    t.json "data"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.bigint "user_id", null: false
  end

  create_table "webauthn_credentials", force: :cascade do |t|
    t.string "external_id", null: false
    t.string "public_key", null: false
    t.string "nickname", null: false
    t.bigint "sign_count", default: 0, null: false
    t.bigint "user_id"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
  end

  add_foreign_key "account_request_certifications", "accounts", column: "account_approve_id", on_delete: :cascade
  add_foreign_key "comment_attachments", "accounts", on_delete: :cascade
  add_foreign_key "comment_attachments", "comments", on_delete: :cascade
  add_foreign_key "comment_favourites", "accounts", on_delete: :cascade
  add_foreign_key "comment_favourites", "comments", on_delete: :cascade
  add_foreign_key "comment_favourites", "favourites", on_delete: :cascade
  add_foreign_key "comment_favourites", "pages", on_delete: :cascade
  add_foreign_key "comment_stats", "comments", on_delete: :cascade
  add_foreign_key "comment_tags", "accounts", on_delete: :cascade
  add_foreign_key "comment_tags", "comments", on_delete: :cascade
  add_foreign_key "comments", "accounts", on_delete: :cascade
  add_foreign_key "comments", "comments", column: "in_reply_to_id", on_delete: :cascade
  add_foreign_key "comments", "comments", on_delete: :cascade
  add_foreign_key "comments", "pages", column: "page_owner_id", on_delete: :cascade
  add_foreign_key "comments", "post_categories", on_delete: :cascade
  add_foreign_key "comments", "statuses", on_delete: :cascade
  add_foreign_key "courses", "accounts", column: "from_account_id", on_delete: :cascade
  add_foreign_key "customer_cares", "accounts"
  add_foreign_key "customer_cares", "pages"
  add_foreign_key "device_tokens", "accounts"
  add_foreign_key "earn_moneys", "accounts", column: "account_approve_id", on_delete: :cascade
  add_foreign_key "group_status_alerts", "comments"
  add_foreign_key "groups", "report_violations", on_delete: :cascade
  add_foreign_key "identity_verifications", "accounts", column: "account_approve_id", on_delete: :cascade
  add_foreign_key "media_attachments", "sounds", on_delete: :cascade
  add_foreign_key "musics", "accounts", column: "account_approve_id", on_delete: :cascade
  add_foreign_key "musics", "accounts", column: "from_account_id", on_delete: :cascade
  add_foreign_key "musics", "media_attachments", column: "copyright_id"
  add_foreign_key "notifications", "pages", column: "page_owner_id", on_delete: :cascade
  add_foreign_key "page_blood_donations", "accounts", column: "account_approve_id", on_delete: :cascade
  add_foreign_key "page_identity_verifications", "accounts", column: "account_approve_id", on_delete: :cascade
  add_foreign_key "page_status_alerts", "comments"
  add_foreign_key "pages", "accounts", column: "account_approve_id", on_delete: :cascade
  add_foreign_key "pages", "accounts", column: "employee_id", on_delete: :cascade
  add_foreign_key "pages", "report_violations", on_delete: :cascade
  add_foreign_key "playlists", "accounts", column: "account_approve_id", on_delete: :cascade
  add_foreign_key "playlists", "accounts", column: "from_account_id", on_delete: :cascade
  add_foreign_key "project_request_invests", "accounts", column: "account_approve_id", on_delete: :cascade
  add_foreign_key "projects", "accounts", column: "account_approve_id", on_delete: :cascade
  add_foreign_key "projects", "accounts", column: "from_account_id", on_delete: :cascade
  add_foreign_key "recruits", "districts", on_delete: :cascade
  add_foreign_key "recruits", "provinces", on_delete: :cascade
  add_foreign_key "recruits", "report_violations", on_delete: :cascade
  add_foreign_key "recruits", "wards", on_delete: :cascade
  add_foreign_key "report_violation_attachments", "media_attachments"
  add_foreign_key "report_violation_attachments", "report_violations"
  add_foreign_key "report_violations", "accounts", column: "account_approve_id", on_delete: :cascade
  add_foreign_key "reports", "accounts", column: "account_approve_id", on_delete: :cascade
  add_foreign_key "request_change_title_pages", "accounts"
  add_foreign_key "request_change_title_pages", "accounts", column: "account_approve_id", on_delete: :cascade
  add_foreign_key "request_change_title_pages", "pages"
  add_foreign_key "sounds", "accounts"
  add_foreign_key "sounds", "accounts", column: "account_approve_id", on_delete: :cascade
  add_foreign_key "sounds", "media_attachments", column: "banner_id", on_delete: :cascade
  add_foreign_key "sounds", "media_attachments", column: "media_id", on_delete: :cascade
  add_foreign_key "statuses", "accounts", column: "share_status_account_id", on_delete: :cascade
  add_foreign_key "statuses", "pages", column: "share_status_page_id", on_delete: :cascade
  add_foreign_key "tags", "accounts", column: "account_approve_id", on_delete: :cascade
  add_foreign_key "un_friend_suggestions", "accounts"
  add_foreign_key "un_friend_suggestions", "accounts", column: "target_account_id", on_delete: :cascade
  add_foreign_key "user_menus", "admin_menus"
  add_foreign_key "user_menus", "users"

  create_view "account_summaries", materialized: true, sql_definition: <<-SQL
      SELECT accounts.id AS account_id,
      mode() WITHIN GROUP (ORDER BY t0.language) AS language,
      mode() WITHIN GROUP (ORDER BY t0.sensitive) AS sensitive
     FROM (accounts
       CROSS JOIN LATERAL ( SELECT statuses.account_id,
              statuses.language,
              statuses.sensitive
             FROM statuses
            WHERE ((statuses.account_id = accounts.id) AND (statuses.deleted_at IS NULL) AND (statuses.reblog_of_id IS NULL))
            ORDER BY statuses.id DESC
           LIMIT 20) t0)
    WHERE ((accounts.suspended_at IS NULL) AND (accounts.silenced_at IS NULL) AND (accounts.moved_to_account_id IS NULL) AND (accounts.discoverable = true) AND (accounts.locked = false))
    GROUP BY accounts.id;
  SQL
  add_index "account_summaries", ["account_id"], name: "index_account_summaries_on_account_id", unique: true, using: :lsm

  create_view "follow_recommendations", materialized: true, sql_definition: <<-SQL
      SELECT t0.account_id,
      sum(t0.rank) AS rank,
      array_agg(t0.reason) AS reason
     FROM ( SELECT account_summaries.account_id,
              ((count(follows.id))::numeric / (1.0 + (count(follows.id))::numeric)) AS rank,
              'most_followed'::text AS reason
             FROM (((follows
               JOIN account_summaries ON ((account_summaries.account_id = follows.target_account_id)))
               JOIN users ON ((users.account_id = follows.account_id)))
               LEFT JOIN follow_recommendation_suppressions ON ((follow_recommendation_suppressions.account_id = follows.target_account_id)))
            WHERE ((users.current_sign_in_at >= (now() - 'P30D'::interval)) AND (account_summaries.sensitive = false) AND (follow_recommendation_suppressions.id IS NULL))
            GROUP BY account_summaries.account_id
           HAVING (count(follows.id) >= 5)
          UNION ALL
           SELECT account_summaries.account_id,
              (sum((status_stats.reblogs_count + status_stats.favourites_count)) / (1.0 + sum((status_stats.reblogs_count + status_stats.favourites_count)))) AS rank,
              'most_interactions'::text AS reason
             FROM (((status_stats
               JOIN statuses ON ((statuses.id = status_stats.status_id)))
               JOIN account_summaries ON ((account_summaries.account_id = statuses.account_id)))
               LEFT JOIN follow_recommendation_suppressions ON ((follow_recommendation_suppressions.account_id = statuses.account_id)))
            WHERE ((statuses.id >= (((date_part('epoch'::text, (now() - 'P30D'::interval)) * (1000)::double precision))::bigint << 16)) AND (account_summaries.sensitive = false) AND (follow_recommendation_suppressions.id IS NULL))
            GROUP BY account_summaries.account_id
           HAVING (sum((status_stats.reblogs_count + status_stats.favourites_count)) >= (5)::numeric)) t0
    GROUP BY t0.account_id
    ORDER BY (sum(t0.rank)) DESC;
  SQL
  add_index "follow_recommendations", ["account_id"], name: "index_follow_recommendations_on_account_id", unique: true, using: :lsm

  create_view "instances", materialized: true, sql_definition: <<-SQL
      WITH domain_counts(domain, accounts_count) AS (
           SELECT accounts.domain,
              count(*) AS accounts_count
             FROM accounts
            WHERE (accounts.domain IS NOT NULL)
            GROUP BY accounts.domain
          )
   SELECT domain_counts.domain,
      domain_counts.accounts_count
     FROM domain_counts
  UNION
   SELECT domain_blocks.domain,
      COALESCE(domain_counts.accounts_count, (0)::bigint) AS accounts_count
     FROM (domain_blocks
       LEFT JOIN domain_counts ON (((domain_counts.domain)::text = (domain_blocks.domain)::text)))
  UNION
   SELECT domain_allows.domain,
      COALESCE(domain_counts.accounts_count, (0)::bigint) AS accounts_count
     FROM (domain_allows
       LEFT JOIN domain_counts ON (((domain_counts.domain)::text = (domain_allows.domain)::text)));
  SQL
  add_index "instances", ["domain"], name: "index_instances_on_domain", unique: true, using: :lsm

end
