class AddDeletedAtToGroup < ActiveRecord::Migration[6.1]
  def change
    add_column :groups, :deleted_at, :datetime
  end
end
