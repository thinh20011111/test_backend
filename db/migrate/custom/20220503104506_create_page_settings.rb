class CreatePageSettings < ActiveRecord::Migration[6.1]
  def change
    create_table :page_settings do |t|
      t.references :page, column: :page_id, index: false, null: false, foreign_key: { to_table: :pages, on_delete: :cascade }
      t.integer :visitor_posts, default: 1
      t.integer :age_restrictions, default: 1
      t.timestamps
    end
  end
end
