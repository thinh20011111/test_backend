class AddDescriptionToMerchantPaymentRequest < ActiveRecord::Migration[6.1]
  def change
    add_column :merchant_payment_requests, :description, :string
  end
end
