# == Schema Information
#
# Table name: allow_notification_posts
#
#  id         :bigint(8)        not null, primary key
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  allow      :boolean          default(TRUE)
#  status_id  :bigint(8)
#  account_id :bigint(8)
#
class AllowNotificationPost < ApplicationRecord
  belongs_to :status, optional: true
  belongs_to :account, optional: true
  validates :status_id, uniqueness: { scope: :account_id }
  validates :account_id, presence: true

  after_commit :remove_relationship_cache
  def remove_relationship_cache
    Rails.cache.delete_matched("status_relationship:#{account_id}:#{status_id}")
  end
end
