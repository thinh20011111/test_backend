class CreateSocialCategories < ActiveRecord::Migration[6.1]
  def change
    create_table :social_categories do |t|
      t.string :name, null: false
      t.string :icon, null: true
	    t.string :url, null: false
      t.timestamps
    end
  end
end
