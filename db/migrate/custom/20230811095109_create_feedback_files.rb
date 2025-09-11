class CreateFeedbackFiles < ActiveRecord::Migration[6.1]
  def change
    create_table :feedback_files do |t|
      t.references :feedback, null: false, foreign_key: true
      t.references :media_attachment, null: false, foreign_key: true
      t.timestamps
    end
  end
end
