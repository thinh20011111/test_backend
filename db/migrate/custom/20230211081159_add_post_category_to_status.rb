class AddPostCategoryToStatus < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def up
    add_reference :statuses, :post_category, column: :post_category_id, index: {algorithm: :concurrently}, null: true
    add_foreign_key :statuses, column: :post_category_id, on_delete: :nullify, validate: false
    Status.where(text_classification: "{doc_hai}").update(post_category_id: 1)
    safety_assured {remove_column :statuses, :text_classification}
  end
  def down
    add_column :statuses, :text_classification, :jsonb
    remove_column :statuses, :post_category_id
  end
end
