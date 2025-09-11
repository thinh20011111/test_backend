class CreateSeriesFollows < ActiveRecord::Migration[6.1]
  def up
    create_table :series_follows do |t|
      t.references :series,  null: false, foreign_key: true
      t.references :account,  null: false, foreign_key: true
      t.timestamps
    end

    add_column :series, :followers_count, :bigint
    change_column_default :series, :followers_count, 0
    Series.update_all(:followers_count => 0)
  end

  def down
    drop_table :series_follows
    remove_column :series, :followers_count
  end
end
