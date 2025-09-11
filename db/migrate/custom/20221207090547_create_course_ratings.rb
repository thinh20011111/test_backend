class CreateCourseRatings < ActiveRecord::Migration[6.1]
  def change
    create_table :course_ratings do |t|
      t.references :course, foreign_key: true
      t.references :account, foreign_key: true
      t.references :comment, index: false, null: true, foreign_key: { to_table: :statuses, on_delete: :cascade }
      t.integer :rating
      t.timestamps
    end
  end
end
