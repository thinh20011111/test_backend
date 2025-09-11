class CreateAccountGeneralInformations < ActiveRecord::Migration[6.1]
  def change
    create_table :account_general_informations do |t|
      t.references :account, index: false, null: false, foreign_key: { to_table: :accounts }
      t.text :description, null: true
      t.references :hometown, foreign_key: { to_table: :places }
      t.references :place_live, foreign_key: { to_table: :places }
      t.text :address, null: true
      t.integer :gender, null: true
      t.integer :birth_date, null: true
      t.integer :birth_month, null: true
      t.integer :birth_year, null: true
      t.string :other_name, null: true
      t.timestamps
    end
  end
end
