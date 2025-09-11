# frozen_string_literal: true
class FinishCampaignFlashSaleWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker

  sidekiq_options retry: true, retry_count: 3, queue: 'flash-sale'

  def perform(campaign_id)
    FinishCampaignFlashSaleService.new.call(campaign_id)
  rescue ActiveRecord::RecordNotFound
    true
  end
end
