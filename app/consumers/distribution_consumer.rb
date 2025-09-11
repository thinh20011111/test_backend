# frozen_string_literal: true

# Example consumer that prints messages payloads
class DistributionConsumer < ApplicationConsumer
  def consume
    messages.each do |message|
      payload = message.payload
      status_id = payload['id']
      @status = Rails.cache.fetch("statuses/#{status_id}", expires_in: ENV.fetch('POST_CACHE_DURATION', 12.hours)) { Status.kept.with_includes.find(status_id) }
      if payload['status'] == 'safe'
        # DistributionWorker.perform_async(@status.id)
        FanOutOnWriteService.new.call(@status)
      else
        @status.update!(post_category_id: Status::CATEGORY_DOC_HAI)
      end
      StatusesIndex.import! @status
    end
  rescue StandardError => e
    puts e.message
  end

  # Run anything upon partition being revoked
  # def revoked
  # end

  # Define here any teardown things you want when Karafka server stops
  # def shutdown
  # end
end
