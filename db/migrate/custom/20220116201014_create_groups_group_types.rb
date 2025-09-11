class CreateGroupsGroupTypes < ActiveRecord::Migration[6.1]
  def change
    create_table :group_types do |t|
      t.string :code, null: false, default: ""
      t.string :name, null: false, default: ""
      t.timestamps
    end
  end
end
