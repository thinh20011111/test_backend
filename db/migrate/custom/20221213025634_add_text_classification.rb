class AddTextClassification < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def up
    add_column :statuses, :text_classification, :string, array: true
    change_column_default :statuses, :text_classification, []
  end

  def down
    remove_column :statuses, :text_classification
  end
end