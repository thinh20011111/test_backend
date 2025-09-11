class CreateGroupsGroupAccounts < ActiveRecord::Migration[6.1]
  def change
    create_table :group_accounts do |t|
      t.belongs_to :group, foreign_key: { on_delete: :cascade }, null: false
      t.belongs_to :account, foreign_key: { on_delete: :cascade }, null: false
      t.boolean :write_permissions, default: false, null: false
      t.string :role, null: true
      t.timestamps
    end
  end
end
