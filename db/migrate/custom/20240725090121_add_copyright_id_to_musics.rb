class AddCopyrightIdToMusics < ActiveRecord::Migration[7.0]
  def up
    add_column :musics, :copyright_id, :bigint
    add_foreign_key :musics, :media_attachments, column: :copyright_id, validate: false
  end

  def down
    remove_column :musics, :copyright_id
    remove_foreign_key :musics, column: :copyright_id
  end
end
