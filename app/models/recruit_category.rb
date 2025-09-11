# == Schema Information
#
# Table name: recruit_categories
#
#  id         :bigint(8)        not null, primary key
#  text       :string           not null
#  code       :string
#  icon       :string
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
class RecruitCategory < ApplicationRecord
  has_many :projects
end
