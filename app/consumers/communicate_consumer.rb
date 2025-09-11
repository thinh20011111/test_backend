# frozen_string_literal: true

# Example consumer that prints messages payloads
class CommunicateConsumer < ApplicationConsumer
  def consume
    messages.each do |message|
      payload = message.payload
      sender = payload['sender']
      receiver = payload['receiver']
      content = payload['message']
    end
  end

  # Run anything upon partition being revoked
  # def revoked
  # end

  # Define here any teardown things you want when Karafka server stops
  # def shutdown
  # end
end
