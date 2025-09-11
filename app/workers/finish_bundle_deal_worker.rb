# frozen_string_literal: true
class FinishBundleDealWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker

  sidekiq_options retry: true, retry_count: 3, queue: 'flash-sale'

  def perform(bundle_deal_id)
    FinishBundleDealService.new.call(bundle_deal_id)
  rescue ActiveRecord::RecordNotFound
    true
  end
end
