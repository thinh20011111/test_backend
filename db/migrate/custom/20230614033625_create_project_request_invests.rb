class CreateProjectRequestInvests < ActiveRecord::Migration[6.1]
  def change
    create_table :project_request_invests do |t|
      t.string :name
      t.string :company
      t.string :address
      t.string :email
      t.string :phone_number
      t.bigint :amount
      t.bigint :share
      t.string :status
      t.references :account,  null: false, foreign_key: true
      t.references :project,  null: false, foreign_key: true
      t.timestamps
    end
  end
end
