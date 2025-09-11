class SizeChartInformations < ActiveRecord::Migration[6.1]
  def change
    create_table :size_chart_informations do |t|
      t.references :size_chart, foreign_key: true
      t.references :measurement, foreign_key: true
      t.string :title
      t.string :value
      t.string :line
      t.timestamps
    end
  end
end
