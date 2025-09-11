# == Schema Information
#
# Table name: merchant_payment_requests
#
#  id           :bigint(8)        not null, primary key
#  account_id   :bigint(8)
#  type_request :string
#  status       :string
#  amount       :float
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  description  :string
#
class MerchantPaymentRequest < ApplicationRecord
  include Paginable
  include Cacheable
  belongs_to :account
  enum type_request: {
    auto: 'auto',
    manual: 'manual',
  }
  enum status: {
    pending: 'pending',
    rejected: 'rejected',
    approved: 'approved',
  }
end
