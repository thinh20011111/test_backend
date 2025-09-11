class CreateProductInvitations < ActiveRecord::Migration[6.1]
  def change
    create_table :product_invitations do |t|
      t.references :account, null: false, foreign_key: true
      t.references :product, null: false, foreign_key: true
      t.references :target_account, column: :target_account_id, index: false, null: false, foreign_key: { to_table: :accounts, on_delete: :cascade }
      t.string :status
      t.timestamps
    end
  end
end
