class CreateEventPages < ActiveRecord::Migration[6.1]
  def change
    create_table :event_pages do |t|
      t.references :event, null: false, foreign_key: true
      t.references :page, null: false, foreign_key: true
      t.timestamps
    end
  end
end
