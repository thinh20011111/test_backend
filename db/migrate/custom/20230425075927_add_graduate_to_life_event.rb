class AddGraduateToLifeEvent < ActiveRecord::Migration[6.1]
  def change
    add_column :life_events, :graduate, :boolean
  end
end
