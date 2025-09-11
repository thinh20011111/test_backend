class AddStatusToRequestTable < ActiveRecord::Migration[6.1]
  def up
    add_column :friendship_requests, :status, :string
    FriendshipRequest.update(status: :pending)
    add_column :group_join_requests, :status, :string
    GroupJoinRequest.update(status: :pending)
    remove_index :group_join_requests,name: "index_group_join_requests_on_account_id_and_group_id"
  end

  def down
    remove_column :friendship_requests, :status, :string
    remove_column :group_join_requests, :status, :string
    add_index :group_join_requests, [:account_id, :group_id], unique: true, algorithm: :concurrently
  end
end
