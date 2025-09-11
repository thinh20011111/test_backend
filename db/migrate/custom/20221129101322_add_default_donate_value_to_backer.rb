class AddDefaultDonateValueToBacker < ActiveRecord::Migration[6.1]
  def up
    change_column_default :backers, :donate_value, 0.0
  end
end
