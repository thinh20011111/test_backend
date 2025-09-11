class AddIsActiveToFlashSale < ActiveRecord::Migration[6.1]
  def up
    add_column :flash_sales, :active, :boolean
    change_column_default :flash_sales, :active, true
    FlashSale.update_all(:active => true)
  end

  def down
    remove_column :flash_sales, :active
  end
end
