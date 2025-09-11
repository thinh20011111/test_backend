# == Schema Information
#
# Table name: product_invitations
#
#  id                :bigint(8)        not null, primary key
#  account_id        :bigint(8)        not null
#  product_id        :bigint(8)        not null
#  target_account_id :bigint(8)        not null
#  status            :string
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#
class ProductInvitation < ApplicationRecord
  include Paginable
  enum status: {
    pending: 'Pending',
    rejected: 'Rejected',
    approved: 'Approved',
  }
  belongs_to :account
  belongs_to :target_account, class_name: 'Account', optional: true
  belongs_to :product
end
