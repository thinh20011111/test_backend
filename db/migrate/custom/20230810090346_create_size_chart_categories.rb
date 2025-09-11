class CreateSizeChartCategories < ActiveRecord::Migration[6.1]
  def change
    create_table :size_chart_categories do |t|
      t.string :title, null: false
      t.bigint :product_category_ids, array: true, default: []
      t.timestamps
    end
  end
end
