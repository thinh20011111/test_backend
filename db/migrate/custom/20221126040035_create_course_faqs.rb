class CreateCourseFaqs < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    create_table :course_faqs do |t|
      t.references :course, foreign_key: true
      t.string :question
      t.string :answer
      t.timestamps
    end
  end
end
