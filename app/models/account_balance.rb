# == Schema Information
#
# Table name: account_balances
#
#  id              :bigint(8)        not null, primary key
#  account_id      :bigint(8)
#  balance         :bigint(8)        default(0)
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  pending_balance :bigint(8)        default(0)
#
class AccountBalance < ApplicationRecord
  validates :account_id, uniqueness: true
end
