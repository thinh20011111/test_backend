class CreateEventHosts < ActiveRecord::Migration[6.1]
  def change
    create_table :event_hosts do |t|
      t.references :event, foreign_key: {on_delete: :cascade }, null: false
      t.references :account,  foreign_key: {on_delete: :cascade }, null: false, unique: true
      t.timestamps
    end
  end
end
