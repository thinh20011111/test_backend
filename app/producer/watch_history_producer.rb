# frozen_string_literal: true
class WatchHistoryProducer
  def self.call(payload)
    category = payload[:category]
    key_type = if category == 'watch'
                 'watch_feed'
               elsif category == 'moment'
                 'moment_feed'
               else
                 'feed'
               end
    Karafka.producer.produce_async(payload: payload.to_json, topic: 'watch_history')
    now = Time.zone.now
    data = payload[:statuses].map do |item|
      if item.page_id.present?
        owner = 'page'
        owner_id = item.page_id
      else
        owner = 'user'
        owner_id = item.account_id
      end
      { account_id: payload[:account_id], status_id: item.id, owner: owner, owner_id: owner_id, visibility: item.visibility, post_type: item.post_type, created_at: now }
    end
    ArticleProducer.call({
                           command: 'read',
                           department: 'user_read',
                           data: data,
                           sender: payload[:account_id],
                           category: category,
                         })
  end
end
