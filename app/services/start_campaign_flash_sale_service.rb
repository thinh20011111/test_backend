# frozen_string_literal: true

class StartCampaignFlashSaleService < BaseService
  def call(campaign_id)
    ActiveRecord::Base.transaction do
      campaign = Campaign.find_by!(id: campaign_id)
      if campaign.status == 'upcoming' && campaign.campaign_type == 'flash_sale'
        flash_sales = campaign.flash_sales.includes(:sale_product_variants)

        flash_sales.each do |flash_sale|
          flash_sale.update!(status: 'now')
          product_variants = flash_sale.sale_product_variants.includes(:product_variant)

          product_variants&.each do |sale_product_variant|
            sale_price = sale_product_variant.sale_price
            sale_quantity = sale_product_variant.sale_quantity
            if sale_product_variant.active
              sale_product_variant.product_variant.update!(sale_price: sale_price, sale_quantity: sale_quantity)
            end
          end
        end
        campaign.update!(status: 'now')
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
