class CreateVouchers < ActiveRecord::Migration[6.1]
  def change
    create_table :vouchers do |t|
      t.references :page, foreign_key: true
      t.references :account, foreign_key: true
      t.string :title, null: false
      t.string :code, null: false
      t.datetime :start_time, null: false
      t.datetime :end_time, null: false
      t.boolean :display_voucher_early, null: true
      t.datetime :start_save_time, null: true
      t.string :voucher_type, null: false
      t.string :reward_type, null: false
      t.string :discount_type, null: false
      t.integer :amount, null: false
      t.integer :maximum_discount_price, null: true
      t.integer :minimum_basket_price, null: false
      t.integer :usage_quantity, null: false
      t.integer :max_distribution_per_buyer, null: false
      t.string :display_setting, null: false
      t.string :applicable_products, null: false
      t.bigint :product_ids, array: true, default: []
      t.integer :used_count, default: 0, null: false
      t.timestamps
    end

    add_index :vouchers, :code, unique: true
  end
end
