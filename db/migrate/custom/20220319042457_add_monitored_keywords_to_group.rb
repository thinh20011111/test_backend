class AddMonitoredKeywordsToGroup < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    add_column :groups, :monitored_keywords, :string, null: false, array: true
    Group.unscoped.update_all(:monitored_keywords => [])
    change_column_default :groups, :monitored_keywords, []
  end
end
