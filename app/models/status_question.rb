# == Schema Information
#
# Table name: status_questions
#
#  id         :bigint(8)        not null, primary key
#  status_id  :bigint(8)        not null
#  account_id :bigint(8)        not null
#  content    :string           not null
#  color      :string
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
class StatusQuestion < ApplicationRecord
  belongs_to :status
  belongs_to :account
end
