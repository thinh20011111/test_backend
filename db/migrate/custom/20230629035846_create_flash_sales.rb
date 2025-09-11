class CreateFlashSales < ActiveRecord::Migration[6.1]
  def change
    create_table :flash_sales do |t|
      t.references :account, null: false, foreign_key: true
      t.references :page, null: false, foreign_key: true
      t.references :campaign, null: false, foreign_key: true
      t.bigint :product_ids, array: true, default: []
      t.string :status
      t.timestamps
    end
  end
end
