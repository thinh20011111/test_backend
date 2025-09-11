class AddSomeFieldInProject < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    add_column :projects, :phone_number, :string
    add_reference :projects, :introduction_video, column: :introduction_video_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :projects, :media_attachments, column: :introduction_video_id, on_delete: :cascade, validate: false
    add_reference :projects, :identity_card_front, column: :identity_card_front_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :projects, :media_attachments, column: :identity_card_front_id, on_delete: :cascade, validate: false
    add_reference :projects, :identity_card_back, column: :identity_card_back_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :projects, :media_attachments, column: :identity_card_back_id, on_delete: :cascade, validate: false
    add_reference :projects, :business_license, column: :business_license_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :projects, :media_attachments, column: :business_license_id, on_delete: :cascade, validate: false
    add_reference :projects, :identity_verification_video, column: :identity_verification_video_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :projects, :media_attachments, column: :identity_verification_video_id, on_delete: :cascade, validate: false
    add_reference :projects, :commitment_form, column: :commitment_form_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :projects, :media_attachments, column: :commitment_form_id, on_delete: :cascade, validate: false
  end
end
