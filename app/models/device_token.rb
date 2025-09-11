# == Schema Information
#
# Table name: device_tokens
#
#  id           :bigint(8)        not null, primary key
#  account_id   :bigint(8)        not null
#  device_id    :string
#  device_token :string
#  platform     :string
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#
class DeviceToken < ApplicationRecord

  enum platform: {
    'android': 'android',
    'ios': 'ios'
  }

  belongs_to :account

  validates :device_token, presence: true
  validates :platform, presence: true
end
