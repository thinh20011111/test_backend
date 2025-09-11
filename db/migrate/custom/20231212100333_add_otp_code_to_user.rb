class AddOtpCodeToUser < ActiveRecord::Migration[6.1]
  def change
    add_column :users, :otp_code, :string
  end
end
