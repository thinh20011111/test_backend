class AddRecruitToStatus < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    add_reference :statuses, :shared_recruit, column: :shared_recruit_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :statuses, :recruits, column: :shared_recruit_id, on_delete: :cascade, validate: false
  end
end
