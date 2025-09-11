class AddVerifyToUser < ActiveRecord::Migration[6.1]
  def up
    add_column :users, :verify, :boolean
  end
end