class UpdateProvinceInPage < ActiveRecord::Migration[6.1]
  def change
    safety_assured { remove_column :pages, :province_id }
    add_column :pages, :province_id, :bigint
  end
end
