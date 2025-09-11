class CreateAccountRelationships < ActiveRecord::Migration[6.1]
  def change
    create_table :account_relationships do |t|
      t.references :account, index: false, null: true, foreign_key: { to_table: :accounts }
      t.references :partner, column: :partner_id, index: false, null: true, foreign_key: { to_table: :accounts }
      t.references :relationship_category, index: false, null: true, foreign_key: { to_table: :relationship_categories }
      t.date :start_date
      t.integer :visibility
      t.index :account_id, unique: true
      t.timestamps
    end
  end
end
