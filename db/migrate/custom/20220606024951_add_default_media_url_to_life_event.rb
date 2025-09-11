class AddDefaultMediaURLToLifeEvent < ActiveRecord::Migration[6.1]
  def change
    add_column :life_events, :default_media_url, :string
  end
end
