class CreatePageStatistics < ActiveRecord::Migration[7.0]
  def change
    create_table :page_statistics do |t|
      t.bigint :page_id, null: false
      t.string :time_range, null: false
      t.integer :time_identity, null: false
      t.integer :post_count
      t.bigint :interaction_count
      t.integer :new_follow_count
    end
    add_index :page_statistics, :page_id
  end
end
