class AddBundleDealToProduct < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    add_reference :products, :bundle_deal, column: :bundle_deal_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :products, :bundle_deals, column: :bundle_deal_id, on_delete: :cascade, validate: false
  end
end
