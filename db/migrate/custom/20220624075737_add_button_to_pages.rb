class AddButtonToPages < ActiveRecord::Migration[6.1]
  def change
    add_column :pages, :button_key, :string
    add_column :pages, :button_value, :jsonb
  end
end
