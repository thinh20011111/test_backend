class CreatePages < ActiveRecord::Migration[6.1]
  def change
    create_table :pages do |t|
      t.references :account, index: false, null: false, foreign_key: { to_table: :accounts, on_delete: :cascade }
      t.references :page_category, index: false, null: false, foreign_key: { to_table: :page_categories, on_delete: :cascade }
      t.references :banner, index: false, null: true, foreign_key: { to_table: :statuses, on_delete: :cascade }
      t.references :avatar, index: false, null: true, foreign_key: { to_table: :statuses, on_delete: :cascade }
      t.string :title, null: false
      t.string :description, null: false
      t.integer :like_count, default: 0
      t.integer :follow_count, default: 0
      t.float :rating, default: 0
      t.integer :review_count, default: 0
      t.references :place, index: false, null: true, foreign_key: { to_table: :places, on_delete: :cascade }
      t.timestamps
    end
  end
end
