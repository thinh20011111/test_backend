class AddLocationToGroup < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def up
    safety_assured {remove_column :groups, :place_id, :bigint}
    add_column :groups, :place_id, :bigint
    add_foreign_key :groups, :pages, column: :place_id, on_delete: :cascade, validate: false
  end

  def down
    safety_assured {remove_column :groups, :place_id}
  end
end
