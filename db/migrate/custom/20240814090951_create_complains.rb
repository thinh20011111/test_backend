class CreateComplains < ActiveRecord::Migration[7.0]
  def change
    create_table :complains do |t|
      t.bigint :account_id, null: false
      t.string :entity_type, null: false
      t.bigint :entity_id, null: false
      t.integer :status
      t.bigint :account_approve_id
      t.text :note
      t.text :note_admin
      t.references :report_violation
      t.timestamps
    end
  end
end
