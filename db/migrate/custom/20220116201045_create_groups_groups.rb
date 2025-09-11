class CreateGroupsGroups < ActiveRecord::Migration[6.1]
  def change
    create_table :groups do |t|
      t.belongs_to :account
      t.belongs_to :group_type
      t.belongs_to :group_category
      t.string :title, null: false
      t.string :description, null: false
      t.integer :member_count, default: 0
      t.integer :request_member_count, default: 0
      t.string :slug, unique:true
      t.string :tags, :string, array: true, default: []
      t.timestamps
    end
  end
end
