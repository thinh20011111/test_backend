class AddColumnTimeRequestLockPage < ActiveRecord::Migration[6.1]
  def change
    add_column :pages, :request_at, :datetime
  end
end
