# == Schema Information
#
# Table name: history_stickers
#
#  id         :bigint(8)        not null, primary key
#  account_id :bigint(8)        not null
#  link       :text             not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
class HistorySticker < ApplicationRecord
  validates :link, presence: true
  validates :account_id, presence: true

  belongs_to :account
end
