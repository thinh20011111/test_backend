class AddDetailTypeToBacker < ActiveRecord::Migration[6.1]
  def change
    add_column :backers, :detail_type, :string
  end
end
