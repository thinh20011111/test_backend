class CreateCourseInvitationHosts < ActiveRecord::Migration[6.1]
  def change
    create_table :course_invitation_hosts do |t|
      t.references :account, null: false, foreign_key: true
      t.references :course, null: false, foreign_key: true
      t.references :target_account, column: :target_account_id, index: false, null: false, foreign_key: { to_table: :accounts, on_delete: :cascade }
      t.string :status
      t.timestamps
    end
  end
end
