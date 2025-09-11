class CreateAccountDisplayFields < ActiveRecord::Migration[6.1]
  def change
    create_table :account_display_fields do |t|
      t.string :field
      t.references :account_general_information, foreign_key: { to_table: :account_general_informations }
      t.integer :visibility
      t.index([:account_general_information_id, :field], unique: true, name: 'by_information_field')
    end

  end
end
