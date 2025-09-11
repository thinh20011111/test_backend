class AddColumnCountReport < ActiveRecord::Migration[6.1]
  def up
    add_column :pages, :count_report, :integer
    change_column_default :pages, :count_report, 0
    Page.update_all(count_report: 0)
  end
  def down
    remove_column :pages, :count_report
  end 
end
