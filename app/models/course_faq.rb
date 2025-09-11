# == Schema Information
#
# Table name: course_faqs
#
#  id         :bigint(8)        not null, primary key
#  course_id  :bigint(8)
#  question   :string
#  answer     :string
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
class CourseFaq < ApplicationRecord
  belongs_to :course
end
