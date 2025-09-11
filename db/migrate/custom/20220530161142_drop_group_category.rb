class DropGroupCategory < ActiveRecord::Migration[6.1]
  def up
    safety_assured {
      remove_column :groups, :group_category_id
      drop_table :group_categories
      add_reference :groups, :category,  foreign_key: true
    }
  end

  def down
    create_table :group_categories do |t|
      t.string :text, null: false, default: ""
      t.timestamps
    end
    add_column :groups, :group_category_id, :integer
    remove_column :groups, :category_id, :integer
  end
end
