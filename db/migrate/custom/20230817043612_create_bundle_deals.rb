class CreateBundleDeals < ActiveRecord::Migration[6.1]
  def change
    create_table :bundle_deals do |t|
      t.references :account, foreign_key: true
      t.references :page, foreign_key: true
      t.string :name, null: false
      t.datetime :start_time, null: false
      t.datetime :end_time, null: false
      t.string :bundle_deal_type, null: false
      t.integer :purchase_limit, null: false
      t.string :status, null: false
      t.string :tier_1, array: true, default: []
      t.string :tier_2, array: true, default: []
      t.string :tier_3, array: true, default: []
      t.bigint :product_ids, array: true, default: []
      t.timestamps
    end
  end
end
