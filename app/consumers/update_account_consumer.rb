# frozen_string_literal: true

# Example consumer that prints messages payloads
class UpdateAccountConsumer < ApplicationConsumer
  def consume
    messages.each do |message|
      payload = message.payload

      account_id = payload['account_id']
      account = Account.find(account_id)
      account.update_category_label(payload['categories'], payload['labels'])
    end
  rescue StandardError => e
    puts e.message
  end
end
