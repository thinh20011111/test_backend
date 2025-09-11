# frozen_string_literal: true

class FinishBundleDealService < BaseService
  def call(bundle_deal_id)
    logger = Logger.new('log/finish_bundle_deal_service.log')
    ActiveRecord::Base.transaction do
      bundle_deal = BundleDeal.find_by!(id: bundle_deal_id)
      if bundle_deal.status == 'now'
        Product.where(id: bundle_deal.product_ids).update_all(bundle_deal_id: nil)
        bundle_deal.update!(status: 'past')
      else
        logger.info("Chiến dịch không hợp lệ. Error: #{e.message}")
        raise Mastodon::ValidationError, 'Chiến dịch không hợp lệ'
      end
    rescue StandardError => e
      logger.info("Error: #{e.message}")
      Rails.logger.error("Error: #{e.message}")
    end
  end
end
