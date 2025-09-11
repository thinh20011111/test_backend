class CreateStatusTargets < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    create_table :status_targets do |t|
      t.references :status, null: false, foreign_key: true
      t.references :account, null: false, foreign_key: true
      t.string :content, null: false
      t.string :color
      t.string :target_status
      t.timestamps
    end
    add_reference :statuses, :status_target, column: :status_target_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :statuses, :status_targets, column: :status_target_id, on_delete: :cascade, validate: false
  end
end
