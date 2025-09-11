# == Schema Information
#
# Table name: account_socials
#
#  id                             :bigint(8)        not null, primary key
#  social_category_id             :bigint(8)
#  text                           :string
#  account_general_information_id :bigint(8)
#  created_at                     :datetime         not null
#  updated_at                     :datetime         not null
#
class AccountSocial < ApplicationRecord
    belongs_to :account_general_information
    belongs_to :social_category
end