# == Schema Information
#
# Table name: page_invitation_follows
#
#  id                :bigint(8)        not null, primary key
#  account_id        :bigint(8)        not null
#  page_id           :bigint(8)        not null
#  target_account_id :bigint(8)        not null
#  status            :string
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#  invitation_type   :string
#
class PageInvitationFollow < ApplicationRecord
  include Paginable
  enum status: {
    pending: 'Pending',
      rejected: 'Rejected',
      approved: 'Approved',
  }

  enum invitation_type: {
    like: 'like',
    follow: 'follow',
  }
  validates :invitation_type, presence: true

  belongs_to :account
  belongs_to :page
  belongs_to :target_account, class_name: 'Account'
  has_one :notification, as: :activity, dependent: :destroy
end
