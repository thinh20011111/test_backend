class AddReferenceIdToBrand < ActiveRecord::Migration[6.1]
  def change
    add_column :brands, :reference_id, :bigint
    remove_index :brands, :name, unique: false
  end
end
