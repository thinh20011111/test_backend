class AddPageToProductRating < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    add_reference :product_ratings, :page, column: :page_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :product_ratings, :pages, column: :page_id, on_delete: :cascade, validate: false
  end
end
