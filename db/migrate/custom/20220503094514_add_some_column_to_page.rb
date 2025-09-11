class AddSomeColumnToPage < ActiveRecord::Migration[6.1]
  def change
    add_column :pages, :email, :string, null: true
    add_column :pages, :phone_number, :string, null: true
    add_column :pages, :whatsapp_number, :string, null: true
    add_column :pages, :website, :string, null: true
    add_column :pages, :policy_link, :string, null: true
    add_column :pages, :impressum, :text, null: true
    add_column :pages, :products, :text, null: true
    add_column :pages, :addition_information, :text, null: true
  end
end
