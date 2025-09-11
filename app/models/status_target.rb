# == Schema Information
#
# Table name: status_targets
#
#  id            :bigint(8)        not null, primary key
#  status_id     :bigint(8)        not null
#  account_id    :bigint(8)        not null
#  content       :string           not null
#  color         :string
#  target_status :string
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#
class StatusTarget < ApplicationRecord
  belongs_to :status
  belongs_to :account
end
