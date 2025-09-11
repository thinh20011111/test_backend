class CreateDistributions < ActiveRecord::Migration[6.1]
  def change
    create_table :distributions do |t|
      t.bigint :entity_id, null: false
      t.string :entity_type, null: false
      t.references :account, null: false, foreign_key: true
      t.bigint :score
      t.string :key
      t.timestamps
    end
  end
end
