class CreateLifeEvents < ActiveRecord::Migration[6.1]
  def change
    create_table :life_events do |t|
      t.string :name
      t.references :place, foreign_key: { to_table: :places }
      t.references :account, index: false, null: true, foreign_key: { to_table: :accounts }
      t.references :partner, column: :partner_id, index: false, null: true, foreign_key: { to_table: :accounts }
      t.references :life_event_category, index: false, null: true, foreign_key: { to_table: :life_event_categories }
      t.references :status, index: false, null: true, foreign_key: { to_table: :statuses }
      t.date :start_date
      t.timestamps
     
    end
  end
end
