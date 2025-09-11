# frozen_string_literal: true
class FriendSuggestProducer
  def self.call(account_id, status_id, post_type, owner_id)
    Karafka.producer.produce_async(payload: { account_id: account_id, status_id: status_id, post_type: post_type, owner_id: owner_id }.to_json, topic: 'friend')
  end
end
