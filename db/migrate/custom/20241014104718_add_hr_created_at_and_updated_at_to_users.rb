class AddHrCreatedAtAndUpdatedAtToUsers < ActiveRecord::Migration[7.0]
  def change
    def up
      add_column :users, :hr_created_at, :timestamp, null: true
      add_column :users, :hr_updated_at, :timestamp, null: true
    end
    def down
      remove_column :users, :hr_created_at
      remove_column :users, :hr_updated_at
    end
  end
end
