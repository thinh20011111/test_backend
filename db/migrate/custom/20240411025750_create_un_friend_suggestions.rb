class CreateUnFriendSuggestions < ActiveRecord::Migration[7.0]
  def change
    create_table :un_friend_suggestions do |t|
      t.references :account, null: false, foreign_key: true
      t.references :target_account, column: :target_account_id, index: false, null: false, foreign_key: { to_table: :accounts, on_delete: :cascade }
      t.timestamps
    end
  end
end
