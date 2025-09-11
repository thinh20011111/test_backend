class CreateReportCategories < ActiveRecord::Migration[6.1]
  def change
    create_table :report_categories do |t|
      t.string :text, null: false
      t.string :code
      t.string :description
      t.references :parent, null: true
      t.timestamps
    end
  end
end
