class CreateFamilyRelationshipCategories < ActiveRecord::Migration[6.1]
  def change
    create_table :family_relationship_categories do |t|
      t.string :code
      t.string :name
      t.string :reverse_relationship, null: true
      t.timestamps
    end
  end
end
