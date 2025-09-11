class RemoveDetailTypeFromTransaction < ActiveRecord::Migration[7.0]
  def up
    safety_assured do
      remove_column :transactions, :detail_type
    end
  end

  def down
    add_column :transactions, :detail_type, :string, null: true
  end
end
