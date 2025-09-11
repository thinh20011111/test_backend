class CreatePageInvitationFollows < ActiveRecord::Migration[6.1]
  def change
    create_table :page_invitation_follows do |t|
      t.references :account, column: :account_id, index: false, null: false, foreign_key: { to_table: :accounts, on_delete: :cascade }
      t.references :page, column: :page_id, index: false, null: false, foreign_key: { to_table: :pages, on_delete: :cascade }
      t.references :target_account, column: :target_account_id, index: false, null: false, foreign_key: { to_table: :accounts, on_delete: :cascade }
      t.string :status 
      t.timestamps
    end
  end
end
