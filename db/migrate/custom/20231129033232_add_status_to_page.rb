class AddStatusToPage < ActiveRecord::Migration[6.1]
  def change
    add_column :pages, :status, :string
    change_column_default :pages, :status, 'active'
    Page.update_all(status: 'active')
  end
end
