class AddLocationToLifeEvent < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def up
    safety_assured {remove_column :life_events, :place_id, :bigint}
    add_column :life_events, :place_id, :bigint
    add_foreign_key :life_events, :pages, column: :place_id, on_delete: :cascade, validate: false
  end

  def down
    safety_assured {remove_column :life_events, :place_id}
  end
end