class AddSomeFieldToPage < ActiveRecord::Migration[6.1]
  def up
    add_column :pages, :country_code, :string
    add_column :pages, :rank, :string
    add_column :pages, :total_score, :string
    add_column :pages, :state, :string
    add_column :pages, :city, :string
    add_column :pages, :street, :string
    add_column :pages, :avatar_url, :string
    safety_assured {remove_column :pages, :place_id, :bigint}
    add_column :pages, :place_id, :string
    change_column_null :pages, :account_id, true
    change_column :pages, :description, :text, null: true
  end

  def down
    remove_column :pages, :country_code, :string
    remove_column :pages, :rank, :string
    remove_column :pages, :total_score, :string
    remove_column :pages, :state, :string
    remove_column :pages, :city, :string
    remove_column :pages, :street, :string
    remove_column :pages, :avatar_url, :string
    remove_column :pages, :place_id, :bigint
    add_column :pages, :place_id, :bigint
  end
end
