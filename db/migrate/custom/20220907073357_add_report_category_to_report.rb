class AddReportCategoryToReport < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    add_reference :reports, :report_category, column: :report_category_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :reports, :report_categories, column: :report_category_id, on_delete: :cascade, validate: false
  end
end
