class CreateSeries < ActiveRecord::Migration[6.1]
  def change
    create_table :series do |t|
      t.attachment :banner, null: true
      t.attachment :avatar, null: true
      t.string :title, null: true
      t.string :description, null: true
      t.integer :media_count, null: true, default: 0
      t.integer :visibility, default: 9, null: false
      t.references :account, foreign_key: {on_delete: :cascade }, null: false
      t.references :page,  foreign_key: {on_delete: :cascade }, null: false
      t.datetime :last_status_at
      t.timestamps
    end
  end
end
