class AddStatusDefaultToTransaction < ActiveRecord::Migration[7.0]
  def up
    change_column_default :transactions, :status, 'pending'
    Transaction.where(status: nil).update_all(status: 'pending')
  end

  def down
  end
end
