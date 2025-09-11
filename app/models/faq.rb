# == Schema Information
#
# Table name: faqs
#
#  id         :bigint(8)        not null, primary key
#  project_id :bigint(8)
#  question   :string
#  answer     :string
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
class Faq < ApplicationRecord
  belongs_to :project
end
