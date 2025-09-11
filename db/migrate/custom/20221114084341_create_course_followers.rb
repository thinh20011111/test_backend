class CreateCourseFollowers < ActiveRecord::Migration[6.1]
  def change
    create_table :course_followers do |t|
      t.references :course, foreign_key: true
      t.bigint :account_id
      t.timestamps
    end
  end
end
