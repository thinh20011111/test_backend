class AddUpdateDisplaynameAtToAccount < ActiveRecord::Migration[6.1]
  def change
    add_column :accounts, :update_display_name_at, :datetime
  end
end
