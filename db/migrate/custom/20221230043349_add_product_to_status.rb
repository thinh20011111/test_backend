class AddProductToStatus < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    add_reference :statuses, :product, column: :product_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :statuses, :products, column: :product_id, on_delete: :cascade, validate: false
    add_reference :statuses, :shared_product, column: :shared_product_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :statuses, :products, column: :shared_product_id, on_delete: :cascade, validate: false
  end
end
