class AddSomeFieldsToProject < ActiveRecord::Migration[6.1]
  def change
    add_column :projects, :address, :text
    add_column :projects, :location, :geometry
    add_column :projects, :risks, :text
    add_column :projects, :refund_policy, :text
    add_column :projects, :note, :text
  end
end
