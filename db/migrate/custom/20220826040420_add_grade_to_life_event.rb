class AddGradeToLifeEvent < ActiveRecord::Migration[6.1]
  def change
    add_column :life_events, :school_type, :string
    add_column :life_events, :icon_url, :string
  end
end
