# == Schema Information
#
# Table name: account_categories
#
#  id          :bigint(8)        not null, primary key
#  category_id :bigint(8)        not null
#  account_id  :bigint(8)        not null
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#
class AccountCategory < ApplicationRecord
  belongs_to :account
  belongs_to :category
end
