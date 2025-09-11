class AddStatusToGroupInvtitaion < ActiveRecord::Migration[6.1]
  def change
    add_column :group_invitations, :status, :string
  end
end
