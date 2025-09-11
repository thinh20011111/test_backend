# frozen_string_literal: true
# == Schema Information
#
# Table name: bookmarks
#
#  id                     :bigint(8)        not null, primary key
#  account_id             :bigint(8)        not null
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#  entity_id              :bigint(8)
#  entity_type            :string
#  bookmark_collection_id :bigint(8)
#

class Bookmark < ApplicationRecord
  include Paginable
  include Cacheable
  update_index('statuses', :status) if Chewy.enabled?

  belongs_to :account, inverse_of: :bookmarks

  validates :entity_id, uniqueness: { scope: :account_id }, presence: true
  enum entity_type: {
    Status: 'Status',
    Page: 'Page',
  }
  belongs_to :bookmark_collection, optional: true
  belongs_to :entity, polymorphic: true, optional: true
  belongs_to :status, foreign_key: 'entity_id', optional: true
  belongs_to :page, foreign_key: 'entity_id', optional: true

  after_commit :remove_relationship_cache
  def remove_relationship_cache
    Rails.cache.delete_matched("status_relationship:#{account_id}:#{entity_id}")
  end

  # before_validation do
  #   # self.status = status.reblog if status&.reblog?
  # end

  # after_destroy :invalidate_cleanup_info

  # def invalidate_cleanup_info
  #   return unless status&.account_id == account_id && account.local?

  #   account.statuses_cleanup_policy&.invalidate_last_inspected(status, :unbookmark)
  # end
end
