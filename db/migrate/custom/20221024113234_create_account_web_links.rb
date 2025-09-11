class CreateAccountWebLinks < ActiveRecord::Migration[6.1]
  def change
    create_table :account_web_links do |t|
      t.string :url, null:false
      t.references :account_general_information, foreign_key: true
      t.timestamps
    end
  end
end
