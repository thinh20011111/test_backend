class AddReviseAtToGroupType < ActiveRecord::Migration[6.1]
  def change
    add_column :statuses, :revised_at, :datetime, null: true, default: nil
  end
end
