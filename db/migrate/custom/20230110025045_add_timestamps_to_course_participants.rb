class AddTimestampsToCourseParticipants < ActiveRecord::Migration[6.1]
  def change
    add_column :course_participants, :created_at, :datetime
    add_column :course_participants, :updated_at, :datetime
  end
end
