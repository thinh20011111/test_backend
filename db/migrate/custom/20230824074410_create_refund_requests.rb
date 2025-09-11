class CreateRefundRequests < ActiveRecord::Migration[6.1]
  def change
    create_table :refund_requests do |t|
      t.references :account, foreign_key: true
      t.references :order, foreign_key: true
      t.references :media, column: :media_id, index: false, foreign_key: { to_table: :media_attachments, on_delete: :cascade }
      t.references :image_1, column: :image_1_id, index: false, foreign_key: { to_table: :media_attachments, on_delete: :cascade }
      t.references :image_2, column: :image_2_id, index: false, foreign_key: { to_table: :media_attachments, on_delete: :cascade }
      t.references :image_3, column: :image_3_id, index: false, foreign_key: { to_table: :media_attachments, on_delete: :cascade }
      t.string :status
      t.string :shop_comfirm
      t.string :buyer_description
      t.string :shop_description
      t.timestamps
    end
  end
end
