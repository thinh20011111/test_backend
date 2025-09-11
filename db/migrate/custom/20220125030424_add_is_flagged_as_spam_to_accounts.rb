class AddIsFlaggedAsSpamToAccounts < ActiveRecord::Migration[6.1]
  def up
    safety_assured { add_column :accounts, :is_flagged_as_spam, :bool, default: false, null: false }
  end

  def down
    remove_column :accounts, :is_flagged_as_spam
  end
end
