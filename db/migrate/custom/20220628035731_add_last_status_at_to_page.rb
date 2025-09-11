class AddLastStatusAtToPage < ActiveRecord::Migration[6.1]
  def change
    add_column :pages, :last_status_at, :datetime
    add_column :groups, :last_status_at, :datetime
    add_column :pages, :statuses_count, :integer
    add_column :groups, :statuses_count, :integer
  end
end
