class AddSomeFieldsToLifeEvent < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    add_reference :life_events, :page, column: :page_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :life_events, :pages, column: :page_id, on_delete: :cascade, validate: false
    add_column :life_events, :company, :string
    add_column :life_events, :position, :string
    add_column :life_events, :city, :string
    add_column :life_events, :description, :string
    add_column :life_events, :currently, :boolean
    add_column :life_events, :end_date, :datetime
    add_column :life_events, :visibility, :integer
    add_column :life_events, :concentration1, :string
    add_column :life_events, :concentration2, :string
    add_column :life_events, :concentration3, :string
    add_column :life_events, :attended_for, :string
    add_column :life_events, :degree, :string
  end
end
