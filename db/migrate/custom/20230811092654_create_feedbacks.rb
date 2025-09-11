class CreateFeedbacks < ActiveRecord::Migration[6.1]
  def change
    create_table :feedbacks do |t|
      t.references :account, null: false, foreign_key: true
      t.references :feedback_category, null: false, foreign_key: true
      t.text :description
      t.text :note
      t.string :feedback_type
      t.string :status
      t.references :from_account,  column: :from_account_id, index: false, foreign_key: { to_table: :accounts, on_delete: :cascade }
      t.timestamps
    end
  end
end
