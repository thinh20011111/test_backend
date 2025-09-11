class CreateRecruitFollowers < ActiveRecord::Migration[6.1]
  def change
    create_table :recruit_followers do |t|
      t.references :recruit, foreign_key: true
      t.bigint :account_id
      t.timestamps
    end
  end
end
