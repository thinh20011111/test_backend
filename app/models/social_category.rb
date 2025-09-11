# == Schema Information
#
# Table name: social_categories
#
#  id         :bigint(8)        not null, primary key
#  name       :string           not null
#  icon       :string
#  url        :string           not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
class SocialCategory < ApplicationRecord

end
