class AddEntityToTransaction < ActiveRecord::Migration[6.1]
  def change
    add_column :transactions, :entity_id, :bigint, null: true
    add_column :transactions, :entity_type, :string, null: true
    add_column :transactions, :detail_type, :string, null: true
  end
end
