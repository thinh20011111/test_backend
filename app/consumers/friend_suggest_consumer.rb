# frozen_string_literal: true

# Example consumer that prints messages payloads
class FriendSuggestConsumer < ApplicationConsumer
  include Redisable
  def consume
    messages.each do |message|
      payload = message.payload
      puts payload
      account_id = payload['account_id']
      owner_id = payload['owner_id']
      status_id = payload['status_id']
      post_type = payload['post_type']
      redis_key = 'account_follower'
      follower_ids = $redis.zrange("#{redis_key}:#{account_id}", 0, -1)
      type = if post_type == 'watch'
               'watch_feed'
             elsif post_type == 'moment'
               'moment_feed'
             else
               'feed'
             end
      follower_ids.each do |id|
        UserRedisSearch.index_document(type, id, status_id, status_id, 0, owner_id, nil, 'friend')
      end
    end
  end

  # Run anything upon partition being revoked
  # def revoked
  # end

  # Define here any teardown things you want when Karafka server stops
  # def shutdown
  # end
end
