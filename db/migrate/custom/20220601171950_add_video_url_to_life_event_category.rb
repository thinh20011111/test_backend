class AddVideoURLToLifeEventCategory < ActiveRecord::Migration[6.1]
  def change
    add_column :life_event_categories, :video_url, :string
  end
end
