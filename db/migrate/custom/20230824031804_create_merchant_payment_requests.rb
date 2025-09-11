class CreateMerchantPaymentRequests < ActiveRecord::Migration[6.1]
  def change
    create_table :merchant_payment_requests do |t|
      t.references :account, foreign_key: true
      t.string :type_request
      t.string :status
      t.float :amount
      t.timestamps
    end
  end
end
