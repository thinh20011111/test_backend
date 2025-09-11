class CreateCourseParticipants < ActiveRecord::Migration[6.1]
  def change
    create_table :course_participants do |t|
      t.references :account, foreign_key: true
      t.references :course, foreign_key: true
      t.float :price, default: 0.0
    end
  end
end
