class AddGenderToAccount < ActiveRecord::Migration[6.1]
  def change
    add_column :accounts, :gender, :integer
  end
end
