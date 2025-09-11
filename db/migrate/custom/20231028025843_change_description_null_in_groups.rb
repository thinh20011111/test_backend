class ChangeDescriptionNullInGroups < ActiveRecord::Migration[6.1]
  def change
    change_column :groups, :description, :string, null: true
  end
end
