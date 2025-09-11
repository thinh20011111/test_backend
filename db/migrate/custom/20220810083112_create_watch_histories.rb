class CreateWatchHistories < ActiveRecord::Migration[6.1]
  def change
    create_table :watch_histories do |t|
      t.references :status, foreign_key: {on_delete: :cascade }, null: false
      t.references :account, foreign_key: {on_delete: :cascade }, null: false
      t.string :action_type, null: false
      t.timestamps
    end
  end
end
