# frozen_string_literal: true

class RemovePageDistributionWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker
  include ExponentialBackoff
  include Redisable

  sidekiq_options queue: 'pull', retry: 3

  def perform(page_id)
    page = Page.find_by(id: page_id)
    Distribution.where(entity_type: 'Status', entity_id: page.statuses.select(:id)).find_each do |distribution|
      redis.zrem(distribution.key, distribution.entity_id)
    end

    Distribution.where(entity_type: 'Page', entity_id: page_id).find_each do |page_distribution|
      redis.zrem(page_distribution.key, page_distribution.entity_id)
    end

    Distribution.where(entity_type: 'Status', entity_id: page.statuses.select(:id)).delete_all
    Distribution.where(entity_type: 'Page', entity_id: page_id).delete_all
    SearchHistory.where(entity_type: 'Page', entity_id: page_id).delete_all
  end
end
