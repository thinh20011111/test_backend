class CreateRelationshipCategories < ActiveRecord::Migration[6.1]
  def change
    create_table :relationship_categories do |t|
      t.string :code
      t.string :name
      t.boolean :has_partner, default: false
      t.timestamps
    end
  end
end
