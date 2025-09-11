class AddDescriptionToGroupType < ActiveRecord::Migration[6.1]
  def change
    safety_assured {
      add_column :group_types, :description, :string
      add_column :group_types, :icon, :string
      remove_column :group_types, :code, :string
    }
  end
end
