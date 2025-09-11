# frozen_string_literal: true

class LockPageWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker
  include ExponentialBackoff
  include Redisable

  sidekiq_options queue: 'pull', retry: 3

  def perform(page_id, status)
    Page.find_by(id: page_id).update(status: status)
    # RemovePageDistributionWorker.perform_async(page_id) if status == 'locked'
  end
end
