class AddSizeChartToProduct < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    add_reference :products, :size_chart, column: :size_chart_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :products, :size_charts, column: :size_chart_id, on_delete: :cascade, validate: false
  end
end
