# frozen_string_literal: true
class ArticleProducer
  def self.call(payload)
    Karafka.producer.produce_async(payload: payload.to_json, topic: 'article')
  end
end
