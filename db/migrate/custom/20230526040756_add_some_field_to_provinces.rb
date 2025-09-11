class AddSomeFieldToProvinces < ActiveRecord::Migration[6.1]
  def change
    add_column :provinces, :province_id, :integer
    add_column :provinces, :province_name, :string
    add_column :provinces, :country_id, :integer
    add_column :provinces, :province_code, :integer
    add_column :provinces, :name_extension, :string
    add_column :provinces, :is_enable, :integer
    add_column :provinces, :region_id, :integer
    add_column :provinces, :region_cpn, :integer
    add_column :provinces, :can_update_cod, :boolean
    add_column :provinces, :status, :integer
  end
end
