class CreatePageGroups < ActiveRecord::Migration[6.1]
  def change
    create_table :page_groups do |t|
      t.references :page, column: :page_id, index: false, null: false, foreign_key: { to_table: :pages, on_delete: :cascade }
      t.references :group, column: :group_id, index: false, null: false, foreign_key: { to_table: :groups, on_delete: :cascade }
      t.timestamps
    end
  end
end
