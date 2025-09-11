class CreateBanks < ActiveRecord::Migration[6.1]
  def change
    create_table :banks do |t|
      t.string :bank_name, null: false
      t.integer :valid_lengths, array: true, default: []
      t.bigint :reference_id
      t.timestamps
    end
  end
end
