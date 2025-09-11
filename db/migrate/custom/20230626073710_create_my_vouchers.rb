class CreateMyVouchers < ActiveRecord::Migration[6.1]
  def change
    create_table :my_vouchers do |t|
      t.references :account, null: false, foreign_key: true
      t.references :voucher, null: false, foreign_key: true
      t.timestamps
    end
  end
end
