# == Schema Information
#
# Table name: recruit_invitations
#
#  id                :bigint(8)        not null, primary key
#  account_id        :bigint(8)        not null
#  recruit_id        :bigint(8)        not null
#  target_account_id :bigint(8)        not null
#  status            :string
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#
class RecruitInvitation < ApplicationRecord
  include Paginable
  include Cacheable
  after_commit :remove_relationship
  enum status: {
    pending: 'Pending',
    rejected: 'Rejected',
    approved: 'Approved',
  }
  belongs_to :account
  belongs_to :target_account, class_name: 'Account', optional: true
  belongs_to :recruit
  def remove_relationship
    Rails.cache.delete_matched("recruit_relationships:#{target_account_id}:#{recruit_id}")
  end

  cache_associated recruit: [:recruit_category, :province, :district, :banner, page: [:page_categories, :avatar_media, :banner], page_owner: [:page_categories, :avatar_media, :banner]],
                   account: [:avatar_media], target_account: [:avatar_media]
end
