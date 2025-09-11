# == Schema Information
#
# Table name: page_invitations
#
#  id                :bigint(8)        not null, primary key
#  account_id        :bigint(8)        not null
#  target_account_id :bigint(8)        not null
#  page_id           :bigint(8)        not null
#  role              :string
#  status            :string
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#
class PageInvitation < ApplicationRecord
  include Paginable
  include Cacheable
  # validates :target_account_id, uniqueness: { scope: [:page_id, :role] }
  enum status: {
    pending: 'Pending',
    rejected: 'Rejected',
    approved: 'Approved',
  }
  belongs_to :account
  belongs_to :page
  belongs_to :target_account, class_name: 'Account', optional: true
  has_one :notification, as: :activity, dependent: :destroy
end
