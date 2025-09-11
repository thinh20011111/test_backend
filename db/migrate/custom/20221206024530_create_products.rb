class CreateProducts < ActiveRecord::Migration[6.1]
  def change
    create_table :products do |t|
      t.references :account, foreign_key: true
      t.references :page, foreign_key: true
      t.string :title, null: false
      t.references :product_images, column: :product_images_id, index: false, foreign_key: { to_table: :media_attachments, on_delete: :cascade }
      t.references :product_video, column: :product_video_id, index: false, foreign_key: { to_table: :media_attachments, on_delete: :cascade }
      t.string :description
      t.bigint :product_category_id, null: false
      t.string :brand
      t.integer :visibility, null: false, default: 0
      t.geometry :location
      t.float :rating, default: 0.0
      t.integer :sold, default: 0
      t.timestamps
    end
  end
end
