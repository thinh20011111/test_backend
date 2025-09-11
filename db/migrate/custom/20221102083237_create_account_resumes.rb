class CreateAccountResumes < ActiveRecord::Migration[6.1]
  def change
    create_table :account_resumes do |t|
      t.references :account, null: false, foreign_key: true
      t.string :title
      t.json :account_information
      t.text :template
      t.timestamps
    end
  end
end
