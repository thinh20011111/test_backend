class AddRelationshipStatusToPage < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def up
    add_column :pages, :relationship, :string
    Page.where(page_purpose: [:sell_courses, :sell_products]).update_all(relationship: :lead)
    add_reference :pages, :employee, index: { algorithm: :concurrently }, null: true
    add_foreign_key :pages, :accounts, column: :employee_id, on_delete: :cascade, validate: false
  end
  
  def down
    remove_column :pages, :relationship
    remove_column :pages, :employee_id
  end
end
