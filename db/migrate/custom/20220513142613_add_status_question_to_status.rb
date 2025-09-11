class AddStatusQuestionToStatus < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    add_reference :statuses, :status_question, column: :status_question_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :statuses, :status_questions, column: :status_question_id, on_delete: :cascade, validate: false
  end
end
