class CreateCourseCategories < ActiveRecord::Migration[6.1]
  def change
    create_table :course_categories do |t|
      t.string      :text
      t.references  :parent_category, foreign_key: { to_table: :course_categories }
      t.timestamps
    end
  end
end
