class AddDarkerModeURLToLifeEventCategory < ActiveRecord::Migration[6.1]
  def change
    add_column :life_event_categories, :dark_mode_url, :string
  end
end
