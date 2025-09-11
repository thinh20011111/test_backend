class CreateIdentityVerifications < ActiveRecord::Migration[6.1]
  def change
    create_table :identity_verifications do |t|
      t.references :account, foreign_key: true
      t.string :status, null: false
      t.string :note, null: true
      t.references :identity_card_front, column: :identity_card_front_id, index: false, foreign_key: { to_table: :media_attachments, on_delete: :cascade }
      t.references :identity_card_back, column: :identity_card_back_id, index: false, foreign_key: { to_table: :media_attachments, on_delete: :cascade }
      t.references :identity_verification_video, column: :identity_verification_video_id, index: false, foreign_key: { to_table: :media_attachments, on_delete: :cascade }
      t.timestamps
    end
  end
end
