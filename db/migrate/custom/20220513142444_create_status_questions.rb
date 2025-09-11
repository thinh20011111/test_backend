class CreateStatusQuestions < ActiveRecord::Migration[6.1]
  def change
    create_table :status_questions do |t|
      t.references :status, null: false, foreign_key: true
      t.references :account, null: false, foreign_key: true
      t.string :content, null: false
      t.string :color
      t.timestamps
    end
  end
end
