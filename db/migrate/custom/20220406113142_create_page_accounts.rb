class CreatePageAccounts < ActiveRecord::Migration[6.1]
  def change
    create_table :page_accounts do |t|
      t.belongs_to :page, foreign_key: { on_delete: :cascade }, null: false
      t.belongs_to :account, foreign_key: { on_delete: :cascade }, null: false
      t.string :role, null: true
      t.timestamps
    end
  end
end
