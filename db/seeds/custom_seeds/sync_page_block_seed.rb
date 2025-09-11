TOKEN = ENV['TOKEN_MARKETPLACE']

Page.where(page_purpose: ['sell_products', 'sell_courses']).joins(:page_blocks).includes(:page_blocks).distinct.find_each do |page|
    body = {
        "id": page.id.to_s,
        "page_blocks": page.page_blocks,
      }
    MarketplaceSyncWorker.new.perform('sync_page_marketplace', body.to_json, TOKEN)
    rescue
        MarketplaceSyncWorker.perform_async('sync_page_marketplace', body.to_json, TOKEN)
end

Page.where(page_purpose: ['sell_products', 'sell_courses']).joins(:block_pages).includes(:block_pages).distinct.find_each do |page|
    body = {
        "id": page.id.to_s,
        "block_pages": page.block_pages,
      }
    MarketplaceSyncWorker.new.perform('sync_page_marketplace', body.to_json, TOKEN)
    rescue
        MarketplaceSyncWorker.perform_async('sync_page_marketplace', body.to_json, TOKEN)
end
