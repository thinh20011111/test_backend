class AddUniqueConstraintToBookCollection < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    add_index :bookmark_collections, [:name, :account_id], unique: true, algorithm: :concurrently
  end
end
