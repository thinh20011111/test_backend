class CreateBankBranches < ActiveRecord::Migration[6.1]
  def change
    create_table :bank_branches do |t|
      t.references :bank, foreign_key: true
      t.integer :reference_id
      t.integer :bank_region_id
      t.string :branch_name, null: false
      t.string :code, null: false
      t.timestamps
    end
  end
end
