class CreateSearchHistories < ActiveRecord::Migration[6.1]
  def change
    create_table :search_histories do |t|
      t.references :account, foreign_key: {on_delete: :cascade }, null: false
      t.string :keyword, null: false
      t.bigint :entity_id
      t.string :entity_type
      t.timestamps
    end
  end
end
