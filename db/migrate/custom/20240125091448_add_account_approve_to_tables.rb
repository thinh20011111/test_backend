class AddAccountApproveToTables < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    add_reference :report_violations, :account_approve, index: {algorithm: :concurrently}, null: true
    add_foreign_key :report_violations, :accounts, column: :account_approve_id, on_delete: :cascade, validate: false
    add_reference :reports, :account_approve, index: {algorithm: :concurrently}, null: true
    add_foreign_key :reports, :accounts, column: :account_approve_id, on_delete: :cascade, validate: false
    add_reference :project_request_invests, :account_approve, index: {algorithm: :concurrently}, null: true
    add_foreign_key :project_request_invests, :accounts, column: :account_approve_id, on_delete: :cascade, validate: false
    add_reference :projects, :account_approve, index: {algorithm: :concurrently}, null: true
    add_foreign_key :projects, :accounts, column: :account_approve_id, on_delete: :cascade, validate: false
    add_reference :musics, :account_approve, index: {algorithm: :concurrently}, null: true
    add_foreign_key :musics, :accounts, column: :account_approve_id, on_delete: :cascade, validate: false
    add_reference :playlists, :account_approve, index: {algorithm: :concurrently}, null: true
    add_foreign_key :playlists, :accounts, column: :account_approve_id, on_delete: :cascade, validate: false
    add_reference :earn_moneys, :account_approve, index: {algorithm: :concurrently}, null: true
    add_foreign_key :earn_moneys, :accounts, column: :account_approve_id, on_delete: :cascade, validate: false
    add_reference :identity_verifications, :account_approve, index: {algorithm: :concurrently}, null: true
    add_foreign_key :identity_verifications, :accounts, column: :account_approve_id, on_delete: :cascade, validate: false
    add_reference :account_request_certifications, :account_approve, index: {algorithm: :concurrently}, null: true
    add_foreign_key :account_request_certifications, :accounts, column: :account_approve_id, on_delete: :cascade, validate: false
    add_reference :pages, :account_approve, index: {algorithm: :concurrently}, null: true
    add_foreign_key :pages, :accounts, column: :account_approve_id, on_delete: :cascade, validate: false
    add_reference :tags, :account_approve, index: {algorithm: :concurrently}, null: true
    add_foreign_key :tags, :accounts, column: :account_approve_id, on_delete: :cascade, validate: false
    add_reference :page_blood_donations, :account_approve, index: {algorithm: :concurrently}, null: true
    add_foreign_key :page_blood_donations, :accounts, column: :account_approve_id, on_delete: :cascade, validate: false
  end
end
