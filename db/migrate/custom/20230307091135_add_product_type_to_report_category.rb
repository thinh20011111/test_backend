class AddProductTypeToReportCategory < ActiveRecord::Migration[6.1]
  def change
    add_column :report_categories, :type_report, :string
  end
end
