class AddProvinceToPage < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    add_reference :pages, :province, column: :province_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :pages, :provinces, column: :province_id, on_delete: :cascade, validate: false
    add_column :pages, :zip, :string
    add_column :pages, :location, :geometry
  end
end
