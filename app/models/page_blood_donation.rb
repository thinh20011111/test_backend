# == Schema Information
#
# Table name: page_blood_donations
#
#  id                 :bigint(8)        not null, primary key
#  account_id         :bigint(8)
#  page_id            :bigint(8)
#  status             :string           not null
#  note               :string
#  phone_number       :string
#  email              :string
#  from_account_id    :bigint(8)
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#  account_approve_id :bigint(8)
#
class PageBloodDonation < ApplicationRecord
  include Paginable
  include Cacheable
  validates :page_id, presence: true
  validates :account_id, presence: true

  belongs_to :account
  belongs_to :page
  belongs_to :from_account, class_name: 'Account', foreign_key: 'from_account_id', optional: true
  belongs_to :account_approve, class_name: 'Account', foreign_key: 'account_approve_id', optional: true
  enum status: {
    pending: 'pending',
    rejected: 'rejected',
    approved: 'approved',
  }
end
