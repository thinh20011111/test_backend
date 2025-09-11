# TOKEN = ENV['TOKEN_MARKETPLACE']
# Block.find_in_batches(batch_size: 100) do |batch|
#   payload = {
#       "data": batch.to_json
#   }
#   MarketplaceSyncWorker.new.perform('sync_all_block_user_marketplace', payload.to_json, TOKEN)
#   rescue
#       MarketplaceSyncWorker.perform_async('sync_all_block_user_marketplace', payload.to_json, TOKEN)
# end
# include CacheConcern
# puts ENV.fetch('POST_CACHE_DURATION', 123)
# puts status.cache_key_with_version
# id = 113401341513284771
# a = Rails.cache.read("statuses/#{id}")
# puts a.mentions.inspect
# a = ComplainReport.search_index
# search_results = a.search.where(id: 135..135)


# search_results.results.each do |result|
#   puts result.inspect
# end
# b =  a.search.where(id: '134')
# puts b.id.inspect
# user_id = 12345
# a = UserRedisSearch.search_by_timestamp('feed', 12345, [1730978355, 1730978359])
# FanOutOnWriteService.new.deliver_to_followers(Status.find(113401443810735635))
# a = Status.select(:id, :updated_at).where(id: 113433997940032232).first
# b = Rails.cache.read("statuses/113433997940032232")
# puts b.inspect

# item = Status.select(:id, :updated_at).where(id: 113435569476463162).first
# Rails.cache.write(item, item)

# Status.limit(1000).select(:id, :text, :post_type, :created_at, :account_id).each do |a|
#   ArticleProducer.call({
#     command: 'create_article',
#     department: 'user_post_status',
#     data: [a],
#     sender: a.account_id,
#   })
# end
a = $redisearch.call('FT._LIST')
a.each do |index|
  $redisearch.call('FT.DROPINDEX', index, 'DD')
end
a = $redisearch.call('FT._LIST')

puts a