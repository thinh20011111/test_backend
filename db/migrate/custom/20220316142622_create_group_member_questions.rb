class CreateGroupMemberQuestions < ActiveRecord::Migration[6.1]
  def change
    create_table :group_member_questions do |t|
      t.belongs_to :account, foreign_key: { on_delete: :cascade }, null: false
      t.belongs_to :group, foreign_key: { on_delete: :cascade }, null: false
      t.text :question_text
      t.integer :question_type
      t.string :options, null: false, array: true, default: []
      t.timestamps
    end
  end
end
