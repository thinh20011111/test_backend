class CreateGroupRules < ActiveRecord::Migration[6.1]
  def change
    create_table :group_rules do |t|
      t.belongs_to :account, foreign_key: { on_delete: :cascade }, null: false
      t.belongs_to :group, foreign_key: { on_delete: :cascade }, null: false
      t.string :title
      t.text :description, null: true
      t.float :position
      t.timestamps
    end
  end
end
