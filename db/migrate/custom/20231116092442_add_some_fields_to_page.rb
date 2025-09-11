class AddSomeFieldsToPage < ActiveRecord::Migration[6.1]
  def up
    add_column :pages, :count_approval_products, :integer
    change_column_default :pages, :count_approval_products, 0
    add_column :pages, :approval_time, :datetime
    add_column :pages, :count_return_products, :integer
    change_column_default :pages, :count_return_products, 0
    Page.update_all(count_approval_products: 0, count_return_products: 0, updated_at: Time.zone.now)
    add_column :pages, :pending_identity, :boolean
    change_column_default :pages, :pending_identity, false
  end

  def down
    safety_assured { remove_column :pages, :count_approval_products }
    safety_assured { remove_column :pages, :approval_time }
    safety_assured { remove_column :pages, :count_return_products }
    safety_assured { remove_column :pages, :pending_identity }
  end
end
