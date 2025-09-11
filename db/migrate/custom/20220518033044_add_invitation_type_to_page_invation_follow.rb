class AddInvitationTypeToPageInvationFollow < ActiveRecord::Migration[6.1]
  def change
    add_column :page_invitation_follows, :invitation_type, :string
  end
end
