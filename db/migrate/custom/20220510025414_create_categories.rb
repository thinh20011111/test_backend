class CreateCategories < ActiveRecord::Migration[6.1]
  def change
    create_table :categories do |t|
      t.string :text, null: false
      t.string :code
      t.timestamps
    end
  end
end
