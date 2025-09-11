class AddSomeFieldsToOrder < ActiveRecord::Migration[6.1]
  def change
    add_column :orders, :seller_note, :string
  end
end
