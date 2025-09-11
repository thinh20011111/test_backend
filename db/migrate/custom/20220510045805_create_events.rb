class CreateEvents < ActiveRecord::Migration[6.1]
  def change
    create_table :events do |t|
      t.references :account, null: false, foreign_key: true
      t.references :page, null: true, foreign_key: true
      t.references :group, null: true, foreign_key: true
      t.references :event_category, null: true, foreign_key: true
      t.references :category, null: true, foreign_key: true
      t.references :banner, index: false, null: true, foreign_key: { to_table: :statuses, on_delete: :cascade }

      t.string :title, null: false
      t.text :description, null: false
      t.string :event_type, null: false
      t.integer :visibility, null: false, default: 0
      t.integer :users_interested_count, default: 0
      t.integer :users_going_count, default: 0
      t.integer :users_maybe_count, default: 0
      t.references :place, index: false, null: true, foreign_key: { to_table: :places, on_delete: :cascade }
      t.datetime :start_time
      t.datetime :end_time
      t.text :requirement
      t.timestamps
    end
  end
end
