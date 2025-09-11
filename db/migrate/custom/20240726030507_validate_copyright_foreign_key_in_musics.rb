class ValidateCopyrightForeignKeyInMusics < ActiveRecord::Migration[7.0]
  def change
    validate_foreign_key :musics, :media_attachments, column: :copyright_id
  end
end
