class CreateSizeCharts < ActiveRecord::Migration[6.1]
  def change
    create_table :size_charts do |t|
      t.references :account, foreign_key: true
      t.references :page, foreign_key: true
      t.string :title, null: false
      t.bigint :measurement_ids, array: true, default: []
      t.string :measurements_unit, null: true
      t.bigint :size_chart_category_id
      t.timestamps
    end
  end
end
