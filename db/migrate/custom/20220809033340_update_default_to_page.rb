class UpdateDefaultToPage < ActiveRecord::Migration[6.1]
  def up
    Page.unscoped.update_all(:last_status_at => Time.now.utc)
    change_column_default :pages, :last_status_at, Time.now.utc
    Page.unscoped.update_all(:statuses_count => 0)
    change_column_default :pages, :statuses_count, 0

    Group.unscoped.update_all(:last_status_at => Time.now.utc)
    change_column_default :groups, :last_status_at, Time.now.utc
    Group.unscoped.update_all(:statuses_count => 0)
    change_column_default :groups, :statuses_count, 0
  end
end
