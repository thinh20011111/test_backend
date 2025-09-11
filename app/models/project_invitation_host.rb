# == Schema Information
#
# Table name: project_invitation_hosts
#
#  id                :bigint(8)        not null, primary key
#  project_id        :bigint(8)        not null
#  account_id        :bigint(8)
#  target_account_id :bigint(8)        not null
#  status            :string
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#  page_owner_id     :bigint(8)
#
class ProjectInvitationHost < ApplicationRecord
  include Paginable
  after_commit :remove_relationship
  enum status: {
    pending: 'Pending',
    rejected: 'Rejected',
    approved: 'Approved',
  }
  belongs_to :account
  belongs_to :target_account, class_name: 'Account', optional: true
  belongs_to :project
  belongs_to :page_owner, class_name: 'Page', foreign_key: 'page_id', optional: true

  def remove_relationship
    Rails.cache.delete_matched("project_relationship:#{target_account_id}:#{project_id}")
  end
end
