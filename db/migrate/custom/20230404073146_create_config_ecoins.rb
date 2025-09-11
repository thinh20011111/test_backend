class CreateConfigEcoins < ActiveRecord::Migration[6.1]
  def change
    create_table :config_ecoins do |t|
      t.references :account, null: false, foreign_key: true
      t.integer :ecoin, null: false
      t.integer :vnd, null: false
      t.timestamps
    end
  end
end
