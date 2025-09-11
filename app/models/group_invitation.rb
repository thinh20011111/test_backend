# == Schema Information
#
# Table name: group_invitations
#
#  id                :bigint(8)        not null, primary key
#  account_id        :bigint(8)        not null
#  target_account_id :bigint(8)        not null
#  group_id          :bigint(8)        not null
#  role              :string
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#  status            :string
#
class GroupInvitation < ApplicationRecord
  # validates :target_account_id, uniqueness: { scope: :group_id }
  include Paginable
  include Cacheable
  enum status: {
    pending: 'Pending',
    rejected: 'Rejected',
    approved: 'Approved',
  }
  belongs_to :account
  belongs_to :group
  belongs_to :target_account, class_name: 'Account', optional: true
  has_one :notification, as: :activity, dependent: :destroy

  after_commit :remove_relationship_cache
  
  def remove_relationship_cache
    Rails.cache.delete_matched("group_relationship:#{target_account_id}:#{group_id}")
  end
end
