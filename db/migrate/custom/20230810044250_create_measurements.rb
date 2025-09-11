class CreateMeasurements < ActiveRecord::Migration[6.1]
  def change
    create_table :measurements do |t|
      t.string :title, null: false
      t.string :measurement_type, null: false
      t.string :code
      t.string :values, array: true, default: []
      t.bigint :size_chart_category_id
      t.timestamps
    end
  end
end
