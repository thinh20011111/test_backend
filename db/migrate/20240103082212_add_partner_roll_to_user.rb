class AddPartnerRollToUser < ActiveRecord::Migration[6.1]
  def change
    add_column :users, :partner_roll, :string
  end
end
