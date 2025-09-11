# == Schema Information
#
# Table name: config_ecoins
#
#  id         :bigint(8)        not null, primary key
#  account_id :bigint(8)        not null
#  ecoin      :integer          not null
#  vnd        :integer          not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
class ConfigEcoin < ApplicationRecord
  belongs_to :account
  validates :account, presence: true, uniqueness: true
end
