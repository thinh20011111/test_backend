class UpdateForeignKeyPage < ActiveRecord::Migration[6.1]
  def up
    remove_foreign_key :page_likes, :pages
    add_foreign_key :page_likes, :pages, on_delete: :cascade, validate: false

    remove_foreign_key :page_categories_pages, :pages
    add_foreign_key :page_categories_pages, :pages, on_delete: :cascade, validate: false

    remove_foreign_key :event_pages, :pages
    add_foreign_key :event_pages, :pages, on_delete: :cascade, validate: false

    remove_foreign_key :event_accounts, :events
    add_foreign_key :event_accounts, :events, on_delete: :cascade, validate: false

  end

end
