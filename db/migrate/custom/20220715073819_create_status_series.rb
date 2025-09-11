class CreateStatusSeries < ActiveRecord::Migration[6.1]
  def change
    create_table :status_series do |t|
      t.references :series, foreign_key: {on_delete: :cascade }, null: false
      t.references :status,  foreign_key: {on_delete: :cascade }, null: false, unique: true
      t.float :order, default: 0
      t.timestamps
    end
  end
end
