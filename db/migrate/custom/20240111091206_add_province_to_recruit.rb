class AddProvinceToRecruit < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    add_reference :recruits, :province, column: :province_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :recruits, :provinces, column: :province_id, on_delete: :cascade, validate: false
    add_reference :recruits, :district, column: :district_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :recruits, :districts, column: :district_id, on_delete: :cascade, validate: false
    add_reference :recruits, :ward, column: :ward_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :recruits, :wards, column: :ward_id, on_delete: :cascade, validate: false
  end
end
