class AddSomeFieldToDeliveryAddress < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    add_reference :delivery_addresses, :province, column: :province_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :delivery_addresses, :provinces, column: :province_id, on_delete: :cascade, validate: false
    add_reference :delivery_addresses, :district, column: :district_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :delivery_addresses, :districts, column: :district_id, on_delete: :cascade, validate: false
    add_reference :delivery_addresses, :ward, column: :ward_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :delivery_addresses, :wards, column: :ward_id, on_delete: :cascade, validate: false
  end
end
