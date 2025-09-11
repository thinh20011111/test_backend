class CreateCourses < ActiveRecord::Migration[6.1]
  def change
    create_table :courses do |t|
      t.references :account, foreign_key: true
      t.string :title, null: false
      t.bigint :course_category_id, null: false
      t.float :price, null: false
      t.boolean :free, null: false
      t.string :target_audience
      t.string :description_course
      t.string :description_company
      t.string :benefits
      t.datetime :start_date, null: false
      t.datetime :due_date, null: false
      t.integer :followers_count, default: 0
      t.integer :participants_count, default: 0
      t.float :rating, default: 0
      t.string :status
      t.string :note
      t.integer :visibility, null: false, default: 0
      t.string :address
      t.geometry :location
      t.string :refund_policy
      t.string :phone_number
      t.references :page_owner, column: :page_owner_id, index: false, foreign_key: { to_table: :pages, on_delete: :cascade }
      t.references :banner, column: :banner_id, index: false, foreign_key: { to_table: :media_attachments, on_delete: :cascade }
      t.references :introduction_video, column: :introduction_video_id, index: false, foreign_key: { to_table: :media_attachments, on_delete: :cascade }
      t.timestamps
    end
  end
end
