class CreatePageCategories < ActiveRecord::Migration[6.1]
  def change
    create_table :page_categories do |t|
      t.string :text, null: false, default: ""
      t.string :code, null: false, default: ""
      t.timestamps
    end
  end
end
