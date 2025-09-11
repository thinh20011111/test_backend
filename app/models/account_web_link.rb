# == Schema Information
#
# Table name: account_web_links
#
#  id                             :bigint(8)        not null, primary key
#  url                            :string           not null
#  account_general_information_id :bigint(8)
#  created_at                     :datetime         not null
#  updated_at                     :datetime         not null
#
class AccountWebLink < ApplicationRecord
  belongs_to :account_general_information
  URL_REGEXP = /\A(http|https):\/\/[a-zA-Z0-9 ]*(?:\R[a-zA-Z0-9 ]*)*/
  validates :url, format: { with: URL_REGEXP, message: 'You provided invalid URL' }
end
