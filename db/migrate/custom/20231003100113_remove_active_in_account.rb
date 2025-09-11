class RemoveActiveInAccount < ActiveRecord::Migration[6.1]
  def change
    safety_assured { remove_column :accounts, :active }
  end
end
