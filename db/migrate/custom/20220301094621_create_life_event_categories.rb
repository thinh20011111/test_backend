class CreateLifeEventCategories < ActiveRecord::Migration[6.1]
  def change
    create_table :life_event_categories do |t|
      t.string :code
      t.string :name
      t.references :parent, null: true
      t.string :url, null: true
      t.string :description, null: true
      t.timestamps
    end
  end
end
