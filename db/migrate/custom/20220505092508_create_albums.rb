class CreateAlbums < ActiveRecord::Migration[6.1]
  def change
    create_table :albums do |t|
      t.references :account, column: :account_id, index: false, null: false, foreign_key: { to_table: :accounts, on_delete: :cascade }
      t.string :title, null: false
      t.integer :category
      t.integer :media_count
      t.string :description, null: true
      t.integer :visibility, null: false, default: 0
      t.timestamps
    end
  end
end
