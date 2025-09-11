# == Schema Information
#
# Table name: feedback_categories
#
#  id         :bigint(8)        not null, primary key
#  text       :string           not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
class FeedbackCategory < ApplicationRecord
end
