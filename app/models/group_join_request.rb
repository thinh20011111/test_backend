# == Schema Information
#
# Table name: group_join_requests
#
#  id         :bigint(8)        not null, primary key
#  account_id :bigint(8)        not null
#  group_id   :bigint(8)        not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  status     :string
#

class GroupJoinRequest < ApplicationRecord
  belongs_to :group
  belongs_to :account
  after_commit :remove_relationship_cache
  # validates :account_id, uniqueness: { scope: :group_id }
  enum status: {
    pending: 'Pending',
    rejected: 'Rejected',
    approved: 'Approved',
  }
  def remove_relationship_cache
    Rails.cache.delete_matched("group_relationship:#{account_id}:#{group_id}")
  end

  class << self
    def to_a_paginated_by_id(limit, options = {})
      if options[:min_id]
        paginate_by_min_id(limit, options[:min_id], options[:max_id]).reverse
      else
        paginate_by_max_id(limit, options[:max_id], options[:since_id]).to_a
      end
    end

    def paginate_by_min_id(limit, min_id = nil, max_id = nil)
      query = order(arel_table[:id].asc).limit(limit)
      query = query.where(arel_table[:id].gt(min_id)) if min_id.present?
      query = query.where(arel_table[:id].lt(max_id)) if max_id.present?
      query
    end

    def paginate_by_max_id(limit, max_id = nil, since_id = nil)
      query = order(arel_table[:id].desc).limit(limit)
      query = query.where(arel_table[:id].lt(max_id)) if max_id.present?
      query = query.where(arel_table[:id].gt(since_id)) if since_id.present?
      query
    end
  end
end
