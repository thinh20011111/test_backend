class AddDistrictToPage < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    add_reference :pages, :district, column: :district_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :pages, :districts, column: :district_id, on_delete: :cascade, validate: false
    add_reference :pages, :ward, column: :ward_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :pages, :wards, column: :ward_id, on_delete: :cascade, validate: false
  end
end
