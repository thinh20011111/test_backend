class AddUniqueIndexToFavourite < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    remove_index :favourites, column: [:account_id, :status_id]
    add_index :favourites, [:account_id, :status_id, :page_id], unique: true, algorithm: :concurrently
  end
end
