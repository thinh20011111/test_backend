class CreateEarnMoneys < ActiveRecord::Migration[6.1]
  def change
    create_table :earn_moneys do |t|
      t.references :account, foreign_key: true
      t.bigint :entity_id, null: false
      t.string :entity_type, null: false
      t.string :status, null: false
      t.string :note, null: true
      t.timestamps
    end
  end
end
