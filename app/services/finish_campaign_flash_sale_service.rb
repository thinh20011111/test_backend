# frozen_string_literal: true

class FinishCampaignFlashSaleService < BaseService
  def call(campaign_id)
    ActiveRecord::Base.transaction do
      campaign = Campaign.find_by!(id: campaign_id)
      if campaign.status == 'now'
        flash_sales = campaign.flash_sales.includes(:sale_product_variants)

        flash_sales.each do |flash_sale|
          flash_sale.update!(status: 'past')
          product_variants = flash_sale.sale_product_variants.includes(:product_variant)

          product_variants&.each do |sale_product_variant|
            product_variant = sale_product_variant.product_variant
            inventory_quantity = product_variant.inventory_quantity + product_variant.sale_quantity
            product_variant.update!(inventory_quantity: inventory_quantity, sale_price: nil, sale_quantity: nil)
            $redis.multi do
              $redis.hdel("product_variant:#{id}", 'sale_quantity')
              $redis.hdel("product_variant:#{id}", 'inventory_quantity')
            end
          end
        end
        campaign.update!(status: 'past')
      else
        raise Mastodon::ValidationError, 'Chiến dịch không hợp lệ'
      end
    rescue StandardError => e
      # Xử lý ngoại lệ và ghi log lỗi
      logger = Logger.new('log/start_campaign_flash_sale_service.log')
      logger.info("Error: #{e.message}")
      Rails.logger.error("Error: #{e.message}")
    end
  end
end
