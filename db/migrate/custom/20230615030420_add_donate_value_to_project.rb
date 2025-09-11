class AddDonateValueToProject < ActiveRecord::Migration[6.1]
  def change
    add_column :projects, :donate_value, :float
    change_column_default :projects, :donate_value, 0
    Project.update_all(:donate_value => 0)
  end
end
