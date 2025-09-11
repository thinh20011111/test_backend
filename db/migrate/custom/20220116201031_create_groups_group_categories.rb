class CreateGroupsGroupCategories < ActiveRecord::Migration[6.1]
  def change
    create_table :group_categories do |t|
      t.string :text, null: false, default: ""
      t.timestamps
    end
  end
end
