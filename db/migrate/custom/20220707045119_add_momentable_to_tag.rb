class AddMomentableToTag < ActiveRecord::Migration[6.1]
  def change
    add_column :tags, :momentable, :boolean
  end
end
