class CreateFeedbackCategories < ActiveRecord::Migration[6.1]
  def change
    create_table :feedback_categories do |t|
      t.string :text, null: false
      t.timestamps
    end
  end
end
