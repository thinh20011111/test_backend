class AddDescriptionToMusic < ActiveRecord::Migration[6.1]
  def change
    add_column :musics, :description, :text
  end
end
