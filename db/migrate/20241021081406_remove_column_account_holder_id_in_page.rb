class RemoveColumnAccountHolderIdInPage < ActiveRecord::Migration[7.0]
  def change
    remove_index :pages, :account_holder_id
    safety_assured { remove_column :pages, :account_holder_id }
  end
end
