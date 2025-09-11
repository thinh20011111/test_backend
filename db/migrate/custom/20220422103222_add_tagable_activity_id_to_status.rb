class AddTagableActivityIdToStatus < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    add_foreign_key :statuses, :pages, column: :tagable_page_id, on_delete: :cascade, validate: false
  end
end
