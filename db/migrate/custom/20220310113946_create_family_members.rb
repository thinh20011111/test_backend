class CreateFamilyMembers < ActiveRecord::Migration[6.1]
  def change
    create_table :family_members do |t|
      t.references :account, index: false, null: true, foreign_key: { to_table: :accounts }
      t.references :partner, column: :partner_id, index: false, null: true, foreign_key: { to_table: :accounts }
      t.references :family_relationship_category, index: false, null: true, foreign_key: { to_table: :family_relationship_categories }
      t.date :start_date
      t.integer :visibility
      t.integer :status
      t.timestamps
    end
  
  end
end
