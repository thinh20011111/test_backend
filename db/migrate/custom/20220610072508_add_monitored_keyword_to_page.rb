class AddMonitoredKeywordToPage < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def up
    add_column :pages, :monitored_keywords, :string, null: true, array: true
    Page.unscoped.update_all(:monitored_keywords => [])
    change_column_default :pages, :monitored_keywords, []
    add_column :pages, :is_published, :boolean
    Page.unscoped.update_all(:is_published => true)
    change_column_default :pages, :is_published, true
    add_column :pages, :hours_type, :string
    add_column :pages, :schedule, :jsonb
    add_column :pages, :temporary_hours_status, :string
    add_column :pages, :differently_open_offerings, :jsonb
  end

  def down
    remove_column :pages, :monitored_keywords
    remove_column :pages, :is_published
    remove_column :pages, :hours_type
    remove_column :pages, :schedule
    remove_column :pages, :temporary_hours_status
    remove_column :pages, :differently_open_offerings
  end
end
