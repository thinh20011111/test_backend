class CreateRecruitCategories < ActiveRecord::Migration[6.1]
  def change
    create_table :recruit_categories do |t|
      t.string :text, null: false
      t.string :code
      t.string :icon
      t.timestamps
    end
  end
end
