class CreateGroupMemberAnswers < ActiveRecord::Migration[6.1]
  def change
    create_table :group_member_answers do |t|
      t.references :account, column: :account_id, index: false, null: false, foreign_key: { to_table: :accounts, on_delete: :cascade }
      t.references :question, index: false, null: false, foreign_key: { to_table: :group_member_questions, on_delete: :cascade }
      t.text :answer
      t.timestamps
    end
  end
end
