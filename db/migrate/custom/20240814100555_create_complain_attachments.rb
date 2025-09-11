class CreateComplainAttachments < ActiveRecord::Migration[7.0]
  def change
    create_table :complain_attachments do |t|
      t.references :complain
      t.references :media_attachment
      t.timestamps
    end
  end
end
