class CreateAccountSocials < ActiveRecord::Migration[6.1]
  def change
    create_table :account_socials do |t|
      t.references :social_category, foreign_key: true
      t.string :text
      t.references :account_general_information, foreign_key: true
      t.timestamps
    end
  end
end
