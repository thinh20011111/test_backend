class CreateRecruitApplies < ActiveRecord::Migration[6.1]
  def change
    create_table :recruit_applies do |t|
      t.references :recruit, null: false, foreign_key: true
      t.references :account, null: false, foreign_key: true
      t.string :status
      t.json :account_information
      t.text :template
      t.timestamps
    end
  end
end
