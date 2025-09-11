ids = User.order('current_sign_in_at DESC NULLS LAST').limit(100).select(:id, :account_id, :email).pluck(:account_id)
Karafka.producer.produce_async(payload: { account_id: ids }.to_json, topic: 'user')
