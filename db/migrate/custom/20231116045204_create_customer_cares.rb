class CreateCustomerCares < ActiveRecord::Migration[6.1]
  def change
    create_table :customer_cares do |t|
      t.text :describe
      t.references :page, null: false, foreign_key: true
      t.references :account, null: false, foreign_key: true

      t.timestamps
    end
  end
end

