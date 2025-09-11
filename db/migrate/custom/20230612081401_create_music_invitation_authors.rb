class CreateMusicInvitationAuthors < ActiveRecord::Migration[6.1]
  def change
    create_table :music_invitation_authors do |t|
      t.references :music,  null: false, foreign_key: true
      t.references :account,  null: false, foreign_key: true
      t.references :target_account, column: :target_account_id, index: false, null: false, foreign_key: { to_table: :accounts, on_delete: :cascade }
      t.references :page_owner, column: :page_owner_id, index: false, null: false, foreign_key: { to_table: :pages, on_delete: :cascade }
      t.string :status,  null: false, foreign_key: true
      t.timestamps
    end
  end
end
