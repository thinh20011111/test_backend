class CreateBlockPages < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    create_table :block_pages do |t|
      t.references :page, null: false, foreign_key: true
      t.references :account, null: false, foreign_key: true
      t.timestamps
    end
    add_index :block_pages, [:account_id, :page_id], unique: true, algorithm: :concurrently
  end
end
